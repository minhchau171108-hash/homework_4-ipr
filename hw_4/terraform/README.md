# Terraform: сеть, подсеть, ВМ и группа безопасности (уровень 6)

Запуск в Yandex Cloud Shell. В домашней папке Cloud Shell команда chmod запрещена, поэтому Terraform запускается из /tmp.

```bash
cat > ~/.terraformrc <<'RC'
provider_installation {
  network_mirror {
    url     = "https://terraform-mirror.yandexcloud.net/"
    include = ["registry.terraform.io/*/*"]
  }
  direct {
    exclude = ["registry.terraform.io/*/*"]
  }
}
RC

[ -f ~/.ssh/id_ed25519 ] || ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
mkdir -p /tmp/hw4 && cp main.tf /tmp/hw4/ && cd /tmp/hw4

export YC_TOKEN=$(yc iam create-token)
export YC_CLOUD_ID=<ID облака>
export YC_FOLDER_ID=<ID каталога>

terraform init
terraform plan
terraform apply
terraform destroy
```

Файлы состояния (`*.tfstate`) и ключи в репозиторий не добавляются.
