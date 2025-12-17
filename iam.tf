resource "aws_iam_role" "web" {
  name = "${var.environment}-web-ec2-role"

  assume_role_policy = <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "ec2.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

  tags = {
    Name        = "${var.environment}-web-ec2-role"
    Environment = var.environment
    Terraform   = "true"
  }
}

# EC2 から S3 バケットへメディアのアップロード等を行うための最小限ポリシー
resource "aws_iam_policy" "web_s3" {
  name        = "${var.environment}-web-s3-policy"
  description = "Allow EC2 web instance to access specific S3 bucket for WordPress media"

  policy = <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:ListBucket"
      ],
      "Resource": "${aws_s3_bucket.sample.arn}"
    },
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject"
      ],
      "Resource": "${aws_s3_bucket.sample.arn}/*"
    }
  ]
}
EOF
}

resource "aws_iam_role_policy_attachment" "web_s3" {
  role       = aws_iam_role.web.name
  policy_arn = aws_iam_policy.web_s3.arn
}

# SSH を開けない代わりに Session Manager を使ってログインできるようにするためのマネージドポリシー
resource "aws_iam_role_policy_attachment" "web_ssm" {
  role       = aws_iam_role.web.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "web" {
  name = "${var.environment}-web-ec2-instance-profile"
  role = aws_iam_role.web.name
}


