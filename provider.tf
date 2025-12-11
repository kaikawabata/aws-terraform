terraform {
  // terraformのバージョンを指定
  required_version = ">= 1.6.0"

  // awsプロバイダーのバージョンを指定
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.00"
    }
  }
}

// awsプロバイダーの設定
provider "aws" {
  region = "ap-northeast-1" // 東京リージョン
  profile = "default"
}
