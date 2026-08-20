data "aws_ami" "al2023" {
  most_recent = true
  owners = ["amazon"]
  filter {
    name = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

resource "aws_instance" "dagster" {
  ami = data.aws_ami.al2023.id
  instance_type = "t3.small"
  subnet_id = var.subnet_id
  vpc_security_group_ids = [var.ec2_sg_id]
  key_name = var.key_name

  tags = var.tags
}

output "public_ip" { value = aws_instance.dagster.public_ip }
output "instance_id" { value = aws_instance.dagster.id }