# ДЗ-4: облака

**ФИО:** Ву Нгок Минь Чау

**Ожидаемое количество баллов:** 7 (уровень 6 + бонус за Terraform)

**Terraform-бонусы:** уровень 6 (+1)

## Уровень 4: консоль Yandex Cloud

![Консоль](screenshots/level4.png)

## Уровень 6: сеть и ВМ

Ресурсы созданы через Terraform: [main.tf](terraform/main.tf), [инструкция](terraform/README.md).

| Параметр | Значение |
|---|---|
| Сеть | hw4-net |
| Подсеть | hw4-subnet, ru-central1-a |
| Диапазон подсети | 10.10.0.0/24 |
| ВМ | hw4-vm, Ubuntu 22.04, 2 vCPU (20%), 2 ГБ RAM, диск 10 ГБ |
| Внутренний IP | 10.10.0.3 |
| Внешний IP | 51.250.1.110 |
| Группа безопасности | hw4-ssh: входящий TCP 22, исходящий любой |

### Создание через Terraform

![terraform apply](screenshots/terraform-apply.png)

### Сеть

![Сеть](screenshots/network.png)

### Подсеть

![Подсеть](screenshots/subnet.png)

### ВМ и привязка к подсети

![ВМ](screenshots/vm.png)

### Подключение по SSH

Подключение из Cloud Shell:

```bash
ssh ubuntu@51.250.1.110
```

На ВМ выполнены команды `hostname` и `ip -brief address`:

![SSH](screenshots/ssh.png)
