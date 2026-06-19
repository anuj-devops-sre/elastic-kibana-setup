provider "aws" {
  region = var.aws_region
}

resource "aws_instance" "elk_master" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  vpc_security_group_ids      = [aws_security_group.elk_cluster_sg.id]
  subnet_id                   = var.subnet_id
  associate_public_ip_address = true

  tags = { Name = "elk-master-1" }
}

resource "aws_instance" "elk_data" {
  count                       = 2
  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  vpc_security_group_ids      = [aws_security_group.elk_cluster_sg.id]
  subnet_id                   = var.subnet_id
  associate_public_ip_address = true

  tags = { Name = "elk-data-${count.index + 1}" }
}

resource "aws_ebs_volume" "elk_master_data" {
  availability_zone = aws_instance.elk_master.availability_zone
  size              = 50
  type              = "gp3"
  tags              = { Name = "elk-master-data" }
}

resource "aws_volume_attachment" "elk_master_ebs" {
  device_name  = "/dev/xvdf"
  volume_id    = aws_ebs_volume.elk_master_data.id
  instance_id  = aws_instance.elk_master.id
  force_detach = true
}

resource "aws_ebs_volume" "elk_data_volumes" {
  count             = 2
  availability_zone = aws_instance.elk_data[count.index].availability_zone
  size              = 100
  type              = "gp3"
  tags              = { Name = "elk-data-${count.index + 1}-volume" }
}

resource "aws_volume_attachment" "elk_data_ebs" {
  count        = 2
  device_name  = "/dev/xvdf"
  volume_id    = aws_ebs_volume.elk_data_volumes[count.index].id
  instance_id  = aws_instance.elk_data[count.index].id
  force_detach = true
}

resource "aws_security_group" "elk_cluster_sg" {
  name        = "elk-cluster-sg"
  description = "ELK cluster ports"
  vpc_id      = var.vpc_id

  ingress { from_port = 22;   to_port = 22;   protocol = "tcp"; cidr_blocks = ["0.0.0.0/0"] }
  ingress { from_port = 5601; to_port = 5601; protocol = "tcp"; cidr_blocks = ["0.0.0.0/0"] }
  ingress { from_port = 9200; to_port = 9200; protocol = "tcp"; cidr_blocks = ["0.0.0.0/0"] }
  ingress { from_port = 9300; to_port = 9300; protocol = "tcp"; cidr_blocks = ["0.0.0.0/0"] }
  egress  { from_port = 0;    to_port = 0;    protocol = "-1";  cidr_blocks = ["0.0.0.0/0"] }

  tags = { Name = "elk-cluster-sg" }
}
