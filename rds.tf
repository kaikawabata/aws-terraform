resource "aws_security_group" "db" {
  name        = "${var.environment}-db-sg"
  description = "Allow MySQL/MariaDB from web security group only"
  vpc_id      = aws_vpc.main.id

  # EC2 のセキュリティグループからの 3306 番ポートだけを許可（最小権限）
  ingress {
    description     = "MariaDB from web EC2"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
  }

  # DB から外への通信は基本ほぼ使わないが、OS のアップデート等を考えて全許可にしておく
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.environment}-db-sg"
    Environment = var.environment
    Terraform   = "true"
  }
}

# プライベートサブネットを使った DB サブネットグループ
resource "aws_db_subnet_group" "mariadb" {
  name       = "${var.environment}-mariadb-subnets"
  subnet_ids = [for s in aws_subnet.private : s.id]

  tags = {
    Name        = "${var.environment}-mariadb-subnets"
    Environment = var.environment
    Terraform   = "true"
  }
}

resource "aws_db_instance" "mariadb" {
  identifier = "${var.environment}-mariadb"

  engine         = "mariadb"
  instance_class = "db.t3.micro"

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  allocated_storage = 20

  db_subnet_group_name   = aws_db_subnet_group.mariadb.name
  vpc_security_group_ids = [aws_security_group.db.id]

  # パブリックアクセスは無効（プライベートサブネット専用）
  publicly_accessible = false

  multi_az           = false
  storage_encrypted  = true
  backup_retention_period = 0

  deletion_protection = false
  skip_final_snapshot = true

  tags = {
    Name        = "${var.environment}-mariadb"
    Environment = var.environment
    Terraform   = "true"
  }
}


