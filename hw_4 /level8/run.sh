set -e
cd "$(dirname "$0")"
[ -f ~/.ssh/id_ed25519 ] || ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519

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

export YC_TOKEN=$(yc iam create-token)
export YC_CLOUD_ID=b1ghqmkubflc6ehe3fh1
export YC_FOLDER_ID=b1ga8dcq8g1mcne0ukop
terraform init
terraform apply
