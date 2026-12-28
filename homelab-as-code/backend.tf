terraform {
  backend "s3" {
    bucket = "homelab-tfstate"
    key    = "homelab/terraform.tfstate"
    region = "us-east-1"

    endpoints = { s3 = "http://192.168.0.111:9000" }

    use_path_style = true
    use_lockfile   = true

    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
  }
}