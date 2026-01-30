terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 4.49"
    }
  }
}

provider "aws" {
  region = "${var.region}"


  default_tags {
    tags = {
      Project = "Petclinic"
      Environment : var.environment
      Owner : var.owner
    }
  }
}

/* 
  # I know its a bad idea
  access_key = "ASIA3ENGEV"
  secret_key = "Rr7T291JYQQgygYax"
 */


/*

provider "aws" {
  region = "${var.region}"

  access_key = "[access_key]"
  secret_key = "[secret_key]"


  default_tags {
    tags = {
      Project = "Petclinic"
      Environment : var.environment
      Owner : var.owner
    }
  }
}


*/



