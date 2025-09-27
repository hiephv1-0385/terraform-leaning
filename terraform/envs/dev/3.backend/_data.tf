# Data source to get current AWS account information
data "aws_caller_identity" "current" {}

# Data source to get current AWS region
data "aws_region" "current" {}

# Remote state data sources to get outputs from other modules
data "terraform_remote_state" "general" {
  backend = "s3"
  config = {
    bucket = "${var.project}-${var.env}-terraform-state"
    key    = "1.general/terraform.tfstate"
    region = var.region
  }
}

data "terraform_remote_state" "frontend" {
  backend = "s3"
  config = {
    bucket = "${var.project}-${var.env}-terraform-state"
    key    = "2.frontend/terraform.tfstate"
    region = var.region
  }
}
