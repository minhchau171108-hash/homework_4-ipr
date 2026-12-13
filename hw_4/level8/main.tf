terraform {
  required_providers {
    yandex = { source = "yandex-cloud/yandex" }
  }
}

provider "yandex" {
  zone = "ru-central1-a"
}

locals {
  zone    = "ru-central1-a"
  ssh_key = trimspace(file(pathexpand("~/.ssh/id_ed25519.pub")))
}

resource "yandex_vpc_network" "net" {
  name = "hw8-net"
}

resource "yandex_vpc_subnet" "subnet" {
  name           = "hw8-subnet"
  zone           = local.zone
  network_id     = yandex_vpc_network.net.id
  v4_cidr_blocks = ["10.20.0.0/24"]
}

# Балансировщик: HTTP из интернета и проверки его узлов
resource "yandex_vpc_security_group" "alb" {
  name       = "hw8-alb"
  network_id = yandex_vpc_network.net.id

  ingress {
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    protocol          = "TCP"
    port              = 30080
    predefined_target = "loadbalancer_healthchecks"
  }
  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

# Тестовая ВМ (и SSH-прокси): к порту 8080 доступа у неё нет
resource "yandex_vpc_security_group" "tester" {
  name       = "hw8-tester"
  network_id = yandex_vpc_network.net.id

  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

# Backend: 8080 только от балансировщика, SSH только с тестовой ВМ
resource "yandex_vpc_security_group" "web" {
  name       = "hw8-web"
  network_id = yandex_vpc_network.net.id

  ingress {
    protocol          = "TCP"
    port              = 8080
    security_group_id = yandex_vpc_security_group.alb.id
  }
  ingress {
    protocol          = "TCP"
    port              = 22
    security_group_id = yandex_vpc_security_group.tester.id
  }
  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2204-lts"
}

resource "yandex_compute_instance" "web" {
  count       = 2
  name        = "hw8-vm-${count.index + 1}"
  hostname    = "vm-${count.index + 1}"
  platform_id = "standard-v3"

  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20
  }
  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = 10
      type     = count.index == 0 ? "network-ssd" : "network-hdd"
    }
  }
  network_interface {
    subnet_id          = yandex_vpc_subnet.subnet.id
    nat                = false
    security_group_ids = [yandex_vpc_security_group.web.id]
  }
  metadata = {
    user-data = <<-CLOUD
      #cloud-config
      users:
        - name: ubuntu
          shell: /bin/bash
          sudo: "ALL=(ALL) NOPASSWD:ALL"
          ssh_authorized_keys:
            - ${local.ssh_key}
      write_files:
        - path: /opt/web.py
          encoding: b64
          content: ${base64encode(file("${path.module}/web.py"))}
        - path: /etc/systemd/system/web.service
          content: |
            [Unit]
            Description=hw8 web
            After=network-online.target
            [Service]
            ExecStart=/usr/bin/python3 /opt/web.py
            Restart=always
            [Install]
            WantedBy=multi-user.target
      runcmd:
        - systemctl daemon-reload
        - systemctl enable --now web
    CLOUD
  }
}

resource "yandex_compute_instance" "tester" {
  name        = "hw8-tester"
  hostname    = "tester"
  platform_id = "standard-v3"

  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20
  }
  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = 10
    }
  }
  network_interface {
    subnet_id          = yandex_vpc_subnet.subnet.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.tester.id]
  }
  metadata = {
    ssh-keys = "ubuntu:${local.ssh_key}"
  }
}

resource "yandex_alb_target_group" "tg" {
  name = "hw8-tg"

  dynamic "target" {
    for_each = yandex_compute_instance.web
    content {
      subnet_id  = yandex_vpc_subnet.subnet.id
      ip_address = target.value.network_interface[0].ip_address
    }
  }
}

resource "yandex_alb_backend_group" "bg" {
  name = "hw8-bg"

  http_backend {
    name             = "web"
    weight           = 1
    port             = 8080
    target_group_ids = [yandex_alb_target_group.tg.id]

    healthcheck {
      timeout             = "1s"
      interval            = "2s"
      healthy_threshold   = 2
      unhealthy_threshold = 2
      http_healthcheck {
        path = "/health"
      }
    }
  }
}

resource "yandex_alb_http_router" "router" {
  name = "hw8-router"
}

resource "yandex_alb_virtual_host" "vh" {
  name           = "hw8-vh"
  http_router_id = yandex_alb_http_router.router.id

  route {
    name = "root"
    http_route {
      http_route_action {
        backend_group_id = yandex_alb_backend_group.bg.id
      }
    }
  }
}

resource "yandex_alb_load_balancer" "alb" {
  name               = "hw8-alb"
  network_id         = yandex_vpc_network.net.id
  security_group_ids = [yandex_vpc_security_group.alb.id]

  allocation_policy {
    location {
      zone_id   = local.zone
      subnet_id = yandex_vpc_subnet.subnet.id
    }
  }

  listener {
    name = "http"
    endpoint {
      address {
        external_ipv4_address {}
      }
      ports = [80]
    }
    http {
      handler {
        http_router_id = yandex_alb_http_router.router.id
      }
    }
  }

  depends_on = [yandex_alb_virtual_host.vh]
}

output "balancer_ip" {
  value = yandex_alb_load_balancer.alb.listener[0].endpoint[0].address[0].external_ipv4_address[0].address
}

output "web_internal_ips" {
  value = yandex_compute_instance.web[*].network_interface[0].ip_address
}

output "tester_ip" {
  value = yandex_compute_instance.tester.network_interface[0].nat_ip_address
}
