# ДЗ-4: облака

**ФИО:** Ву Нгок Минь Чау

**Ожидаемое количество баллов:** 10 (уровень 8 + бонусы за Terraform для уровней 6 и 8)

**Terraform-бонусы:** уровень 6 (+1), уровень 8 (+1)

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

## Уровень 8: две ВМ за балансировщиком

Ресурсы созданы через Terraform: [main.tf](level8/main.tf), [web.py](level8/web.py), [инструкция](level8/README.md).

### Схема

```mermaid
flowchart LR
    U[Клиент из интернета] -->|TCP 80| ALB[Application Load Balancer<br>89.169.147.235]
    ALB -->|8080, health check /health| V1[vm-1<br>10.20.0.14]
    ALB -->|8080, health check /health| V2[vm-2<br>10.20.0.7]
    U -->|SSH 22| T[tester<br>89.169.149.10]
    T -->|только SSH 22| V1
    T -->|только SSH 22| V2
    T -. 8080 закрыт .-> V2
```

Сеть `hw8-net`, подсеть `hw8-subnet` 10.20.0.0/24. У backend-ВМ нет публичных IP. Health check: `GET /health`, интервал 2 с, таймаут 1 с, порог 2 проверки.

Диск vm-1 имеет тип network-ssd, потому что квота network-hdd в зоне была исчерпана. Из-за этого ресурсы создавались двумя запусками `apply`; на скриншоте показан второй.

![terraform apply](screenshots/l8-apply.png)

### Настройки доступа

Backend-ВМ (`hw8-web`): порт 8080 только от группы балансировщика, SSH только от тестовой ВМ.

![hw8-web](screenshots/l8-sg-web.png)

Балансировщик (`hw8-alb`): порт 80 из интернета, порт 30080 для проверок узлов балансировщика.

![hw8-alb](screenshots/l8-sg-alb.png)

### Проверка 1: отвечают обе ВМ, публичных IP у них нет

![Балансировка](screenshots/l8-balancing.png)

### Проверка 2: прямой доступ закрыт

С тестовой ВМ той же сети запрос на `10.20.0.7:8080` завершается по таймауту.

### Проверка 3: отказ одной ВМ

Сервис на vm-1 остановлен, после срабатывания health checks все запросы обслуживает vm-2.

![Проверки 2 и 3](screenshots/l8-checks.png)
