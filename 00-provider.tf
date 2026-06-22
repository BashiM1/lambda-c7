terraform {
  required_version = "~>1.14"

  backend "s3" {
    bucket       = "lambda-c7-tfstate-639901417310"
    key          = "lambda-c7/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    use_lockfile = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}


provider "aws" {
  region = var.region
}
