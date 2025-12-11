resource "aws_security_group" "web" {
  name        = "${var.environment}-web-sg"
  description = "Allow HTTP and HTTPS from the Internet"
  vpc_id      = aws_vpc.main.id

  # HTTP (80) を全世界から許可
  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS (443) を全世界から許可
  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # アウトバウンドは全許可（EC2 からインターネットへの接続を許可）
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.environment}-web-sg"
    Environment = var.environment
    Terraform   = "true"
  }
}

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

resource "aws_instance" "web" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.web.id]

  associate_public_ip_address = true

  # 起動時に Apache + PHP をインストールして簡単なテストページを配置
  # （まずは HTTP 通信の確認だけを目的としています）
  user_data = <<-EOF
              #!/bin/bash
              dnf update -y
              dnf install -y httpd php php-mysqlnd

              systemctl enable httpd
              systemctl start httpd

              cat << 'EOPAGE' > /var/www/html/index.php
              <?php
              echo "Hello from Terraform EC2 (Apache + PHP)";
              ?>
              EOPAGE
              EOF

  # user_data を変更したらインスタンスを作り直す
  user_data_replace_on_change = true

  tags = {
    Name        = "${var.environment}-web-ec2"
    Environment = var.environment
    Terraform   = "true"
  }
}
