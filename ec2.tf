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

  # IAMインスタンスプロファイル（S3アクセス & SSM セッションマネージャ用）
  iam_instance_profile = aws_iam_instance_profile.web.name

  associate_public_ip_address = true

  # 起動時に Apache + PHP + WordPress をインストールして自動セットアップ
  user_data = <<-EOF
              #!/bin/bash
              set -xe

              # パッケージ更新 & 必要なパッケージのインストール
              dnf update -y
              dnf install -y \
                httpd php php-mysqlnd php-json php-gd php-mbstring php-xml php-curl \
                tar wget

              # Apache 起動 & 自動起動設定
              systemctl enable httpd
              systemctl start httpd

              # デフォルトコンテンツを削除
              rm -rf /var/www/html/*

              # WordPress のダウンロード（日本語版。失敗したら英語版を取得）
              cd /tmp
              if ! curl -fSL https://ja.wordpress.org/latest-ja.tar.gz -o latest.tar.gz; then
                curl -fSL https://wordpress.org/latest.tar.gz -o latest.tar.gz
              fi

              tar -xzf latest.tar.gz
              cp -r wordpress/* /var/www/html/

              # パーミッション設定
              chown -R apache:apache /var/www/html
              find /var/www/html -type d -exec chmod 755 {} \;
              find /var/www/html -type f -exec chmod 644 {} \;

              # wp-config.php を Terraform から渡した RDS 情報で自動生成
              cat > /var/www/html/wp-config.php << 'EOWP'
              <?php
              define( 'DB_NAME', "${var.db_name}" );
              define( 'DB_USER', "${var.db_username}" );
              define( 'DB_PASSWORD', "${var.db_password}" );
              define( 'DB_HOST', "${aws_db_instance.mariadb.address}" );
              define( 'DB_CHARSET', 'utf8' );
              define( 'DB_COLLATE', '' );

              // 認証用ユニークキーとソルト（本番では外部サービス等で生成した値を使うことを推奨）
              define('AUTH_KEY',         'put your unique phrase here');
              define('SECURE_AUTH_KEY',  'put your unique phrase here');
              define('LOGGED_IN_KEY',    'put your unique phrase here');
              define('NONCE_KEY',        'put your unique phrase here');
              define('AUTH_SALT',        'put your unique phrase here');
              define('SECURE_AUTH_SALT', 'put your unique phrase here');
              define('LOGGED_IN_SALT',   'put your unique phrase here');
              define('NONCE_SALT',       'put your unique phrase here');

              $table_prefix = 'wp_';

              define( 'WP_DEBUG', false );

              if ( ! defined( 'ABSPATH' ) ) {
                define( 'ABSPATH', __DIR__ . '/' );
              }

              require_once ABSPATH . 'wp-settings.php';
              EOWP

              # SELinux が有効な場合のために httpd_t へ書き込み許可（AL2023ではデフォルト無効だが念のため）
              if command -v setsebool &>/dev/null; then
                setsebool -P httpd_can_network_connect_db 1 || true
              fi

              systemctl restart httpd
              EOF

  # user_data を変更したらインスタンスを作り直す
  user_data_replace_on_change = true

  tags = {
    Name        = "${var.environment}-web-ec2"
    Environment = var.environment
    Terraform   = "true"
  }
}
