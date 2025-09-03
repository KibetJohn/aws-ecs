terraform {
  required_version = ">= 1.5.7"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.4"
    }
  }
  backend "s3" {
    bucket         	   = "pm-ecs-tfstate"
    key              	   = "state/terraform.tfstate"
    region         	   = "af-south-1"
  }
}
