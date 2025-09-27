terraform {
  backend "s3" {
    bucket         = "flashsale-dev-terraform-state"
    key            = "dev/2.frontend/terraform.tfstate"
    region         = "ap-southeast-1"
    dynamodb_table = "terraform-locks-free"
    encrypt        = true
  }
}
