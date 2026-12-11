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
  description = "SSH access from trusted public IP; outbound connectivity enabled"
  vpc_id      = aws_vpc.compute.id

  ingress {
    description = "SSH from trusted public IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["68.47.44.231/32"]
  }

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
