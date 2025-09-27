terraform {
  backend "s3" {
    bucket         = "flashsale-tf-state-996501093660-1758420627"
    key            = "prod/3.backend/terraform.tfstate"
    region         = "ap-southeast-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}
