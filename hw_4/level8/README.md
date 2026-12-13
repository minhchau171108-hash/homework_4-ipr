# Terraform: балансировщик и две backend-ВМ (уровень 8)

Файлы: `main.tf` (инфраструктура и cloud-init шаблон ВМ), `web.py` (HTTP-сервис), `run.sh` (запуск в Yandex Cloud Shell).

Перед запуском замените в `run.sh` значения `YC_CLOUD_ID` и `YC_FOLDER_ID` на свои.

```bash
bash run.sh          # настройка зеркала и ключа, terraform init и apply
```

После настройки переменных `YC_TOKEN`, `YC_CLOUD_ID`, `YC_FOLDER_ID`:

```bash
terraform init
terraform plan
terraform apply
terraform destroy
```

Запускать нужно из копии репозитория в `/tmp`: в домашней папке Cloud Shell команда chmod запрещена.
