resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags = {
    Name        = "${var.environment}-vpc"
    Environment = var.environment
    Terraform   = "true"
  }
}

# AZの取得
data "aws_availability_zones" "available" {
  state = "available"
}

# パブリックサブネット
resource "aws_subnet" "public" {
  count             = length(var.public_subnets)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.public_subnets[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index]

  map_public_ip_on_launch = true

  tags = {
    Name        = "${var.environment}-public-${data.aws_availability_zones.available.names[count.index]}"
    Environment = var.environment
    Terraform   = "true"
    Type        = "public"
  }
}

# プライベートサブネット
resource "aws_subnet" "private" {
  count             = length(var.private_subnets)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnets[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name        = "${var.environment}-private-${data.aws_availability_zones.available.names[count.index]}"
    Environment = var.environment
    Terraform   = "true"
    Type        = "private"
  }
}