provider "aws" {
  region = "eu-west-2"
}

data "aws_ip_ranges" "ec2_instance_connect" {
  regions  = ["eu-west-2"]
  services = ["EC2_INSTANCE_CONNECT"]
}

data "aws_ami" "ubuntu_arm64" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-arm64-server-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
  filter {
    name   = "architecture"
    values = ["arm64"]
  }
}