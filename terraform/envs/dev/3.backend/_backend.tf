terraform {
  backend "s3" {
    bucket         = "flashsale-dev-terraform-state"
    key            = "dev/3.backend/terraform.tfstate"
    region         = "ap-southeast-1"
    dynamodb_table = "terraform-locks-free"
    encrypt        = true
  }
}
