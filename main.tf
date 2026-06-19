provider "aws" {
  region = var.aws_region
}

resource "aws_instance" "elk" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  vpc_security_group_ids      = [aws_security_group.elk_sg.id]
  subnet_id                   = var.subnet_id
  associate_public_ip_address = true

  tags = {
    Name = "elk-server"
  }
}

resource "aws_security_group" "elk_sg" {
  name        = "elk-sg"
  description = "Allow ELK Stack ports"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 5601
    to_port     = 5601
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 9200
    to_port     = 9200
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 5044
    to_port     = 5044
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "elk-sg"
  }
}

resource "aws_ebs_volume" "elk_data" {
  availability_zone = aws_instance.elk.availability_zone
  size              = 50
  type              = "gp3"

  tags = {
    Name = "elk-data"
  }
}

resource "aws_volume_attachment" "elk_ebs" {
  device_name  = "/dev/xvdf"
  volume_id    = aws_ebs_volume.elk_data.id
  instance_id  = aws_instance.elk.id
  force_detach = true
}
