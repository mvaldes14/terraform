data "aws_ssm_parameter" "ubuntu_2404_ami" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "compute" {
  cidr_block           = "10.40.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "main"
  }
}

resource "aws_internet_gateway" "compute" {
  vpc_id = aws_vpc.compute.id

  tags = {
    Name = "main-igw"
  }
}

resource "aws_subnet" "compute_public" {
  vpc_id                  = aws_vpc.compute.id
  cidr_block              = "10.40.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "main-public"
  }
}

resource "aws_route_table" "compute_public" {
  vpc_id = aws_vpc.compute.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.compute.id
  }

  tags = {
    Name = "main-public"
  }
}

resource "aws_route_table_association" "compute_public" {
  subnet_id      = aws_subnet.compute_public.id
  route_table_id = aws_route_table.compute_public.id
}

resource "aws_security_group" "compute_instance" {
  name        = "compute-instance"
  description = "No inbound access; manage instance through SSM or Tailscale"
  vpc_id      = aws_vpc.compute.id

  egress {
    description = "Outbound connectivity for SSM, updates, and workload"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "compute-instance"
  }
}

resource "aws_iam_role" "compute_instance" {
  name = "compute-instance-ssm"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "compute_ssm" {
  role       = aws_iam_role.compute_instance.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "compute_instance" {
  name = "compute-instance-ssm"
  role = aws_iam_role.compute_instance.name
}

resource "aws_instance" "compute" {
  ami                         = data.aws_ssm_parameter.ubuntu_2404_ami.value
  instance_type               = "c7a.4xlarge"
  subnet_id                   = aws_subnet.compute_public.id
  vpc_security_group_ids      = [aws_security_group.compute_instance.id]
  iam_instance_profile        = aws_iam_instance_profile.compute_instance.name
  associate_public_ip_address = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 50
    encrypted             = true
    delete_on_termination = true
  }

  depends_on = [aws_iam_role_policy_attachment.compute_ssm]

  tags = {
    Name = "compute-c7a-4xlarge"
  }
}

resource "aws_cloudwatch_metric_alarm" "compute_idle" {
  alarm_name          = "compute-instance-idle-stop"
  alarm_description   = "Stop compute instance after 60 minutes at or below 5% average CPU utilization"
  comparison_operator = "LessThanOrEqualToThreshold"
  evaluation_periods  = 12
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 5
  treat_missing_data  = "notBreaching"
  alarm_actions       = ["arn:aws:automate:${var.region}:ec2:stop"]

  dimensions = {
    InstanceId = aws_instance.compute.id
  }
}
