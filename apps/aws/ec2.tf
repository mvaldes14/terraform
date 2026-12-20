data "aws_ssm_parameter" "ubuntu_2404_ami" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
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

resource "aws_eip" "compute" {
  domain = "vpc"

  tags = {
    Name = "DevBox"
  }
}

resource "aws_eip_association" "compute" {
  instance_id   = aws_instance.compute.id
  allocation_id = aws_eip.compute.id
}

resource "aws_instance" "compute" {
  ami                         = "ami-0a084a1652a5603a3"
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

  lifecycle {
    prevent_destroy = true
  }

  depends_on = [aws_iam_role_policy_attachment.compute_ssm]

  tags = {
    Name = "DevBox"
  }
}
