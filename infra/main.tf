data "aws_caller_identity" "current" {}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_s3_bucket" "banking" {
  bucket = var.bucket_name
}

module "iam" {
  source = "./modules/iam"
  project_name = var.project_name
  bucket_arn = data.aws_s3_bucket.banking.arn
  account_id = data.aws_caller_identity.current.account_id
  region = var.aws_region
}

resource "aws_security_group" "ec2_dagster" {
  name = "${var.project_name}-ec2-dagster-sg"
  description = "EC2 Dagster - from SSH personal IP"
  vpc_id = data.aws_vpc.default.id

  ingress {
    description = "personal SSH"
    from_port = 22
    to_port = 22
    protocol = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-ec2-dagster-sg", project = var.project_name }
}

resource "aws_security_group" "redshift" {
  name = "${var.project_name}-redshift-sg"
  description = "Redshift - receive 5439 from EC2 Dagster SG"
  vpc_id = data.aws_vpc.default.id

  ingress {
    description = "Redshift from EC2 Dagster"
    from_port = 5439
    to_port = 5439
    protocol = "tcp"
    security_groups = [aws_security_group.ec2_dagster.id]
  }

  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-redshift-sg", project = var.project_name }
}

module "redshift" {
  source = "./modules/redshift"
  cluster_identifier = "aws-bank-banking"
  redshift_sg_id = aws_security_group.redshift.id
  subnet_ids = data.aws_subnets.default.ids
  iam_role_arn = module.iam.redshift_copy_role_arn
  tags = { project = "aws-bank" }
}

module "ec2_dagster" {
  source = "./modules/ec2_dagster"
  ec2_sg_id = aws_security_group.ec2_dagster.id
  subnet_id = data.aws_subnets.default.ids[0]
  key_name = "aws-bank-dagster"
  tags = { project = "aws-bank" }
}