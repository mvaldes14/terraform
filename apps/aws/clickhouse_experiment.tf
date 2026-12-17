resource "random_id" "clickhouse_bucket" {
  byte_length = 4
}

resource "aws_s3_bucket" "clickhouse_experiment" {
  bucket = "mvaldes-clickhouse-experiment-${random_id.clickhouse_bucket.hex}"
}

resource "aws_s3_bucket_public_access_block" "clickhouse_experiment" {
  bucket                  = aws_s3_bucket.clickhouse_experiment.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_iam_role" "clickhouse_experiment" {
  name = "clickhouse-experiment-instance"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "clickhouse_experiment_ssm" {
  role       = aws_iam_role.clickhouse_experiment.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "clickhouse_experiment_s3" {
  name = "clickhouse-experiment-s3"
  role = aws_iam_role.clickhouse_experiment.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.clickhouse_experiment.arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "${aws_s3_bucket.clickhouse_experiment.arn}/*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "clickhouse_experiment" {
  name = "clickhouse-experiment-instance"
  role = aws_iam_role.clickhouse_experiment.name
}

resource "aws_vpc_endpoint" "clickhouse_s3" {
  vpc_id            = aws_vpc.compute.id
  service_name      = "com.amazonaws.${var.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.compute_public.id]

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = "*"
      Action    = ["s3:ListBucket", "s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
      Resource  = [aws_s3_bucket.clickhouse_experiment.arn, "${aws_s3_bucket.clickhouse_experiment.arn}/*"]
    }]
  })
}

resource "aws_instance" "clickhouse_experiment" {
  ami                         = data.aws_ssm_parameter.ubuntu_2404_ami.value
  instance_type               = var.clickhouse_instance_type
  subnet_id                   = aws_subnet.compute_public.id
  vpc_security_group_ids      = [aws_security_group.compute_instance.id]
  iam_instance_profile        = aws_iam_instance_profile.clickhouse_experiment.name
  associate_public_ip_address = true

  user_data = <<-USERDATA
    #!/bin/bash
    set -euxo pipefail
    apt-get update
    apt-get install -y docker.io docker-compose-v2 awscli
    systemctl enable --now docker
    usermod -aG docker ubuntu
  USERDATA

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 200
    encrypted             = true
    delete_on_termination = true
  }

  depends_on = [aws_iam_role_policy_attachment.clickhouse_experiment_ssm]

  tags = { Name = "clickhouse-experiment" }
}

resource "aws_iam_role" "clickhouse_shutdown" {
  name = "clickhouse-experiment-scheduler"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "scheduler.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "clickhouse_shutdown" {
  name = "stop-clickhouse-experiment"
  role = aws_iam_role.clickhouse_shutdown.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ec2:StopInstances"]
      Resource = aws_instance.clickhouse_experiment.arn
    }]
  })
}

resource "aws_scheduler_schedule" "clickhouse_shutdown" {
  name                         = "clickhouse-experiment-nightly-stop"
  schedule_expression          = "cron(0 20 * * ? *)"
  schedule_expression_timezone = "Etc/UTC"
  state                        = "ENABLED"

  flexible_time_window { mode = "OFF" }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ec2:stopInstances"
    role_arn = aws_iam_role.clickhouse_shutdown.arn
    input    = jsonencode({ InstanceIds = [aws_instance.clickhouse_experiment.id] })
  }
}

output "clickhouse_experiment_instance_id" {
  value = aws_instance.clickhouse_experiment.id
}

output "clickhouse_experiment_bucket" {
  value = aws_s3_bucket.clickhouse_experiment.bucket
}
