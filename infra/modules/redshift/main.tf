resource "aws_redshift_subnet_group" "this" {
  name = "${var.cluster_identifier}-subnet-group"
  subnet_ids = var.subnet_ids
  tags = var.tags
}

resource "random_password" "master" {
  length = 20
  special = false
}

resource "aws_secretsmanager_secret" "redshift_master" {
  name = "${var.cluster_identifier}-master-credentials"
  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "redshift_master" {
  secret_id = aws_secretsmanager_secret.redshift_master.id
  secret_string = jsonencode({
    username = var.master_username
    password = random_password.master.result
  })
}

resource "aws_redshift_cluster" "banking" {
  cluster_identifier = var.cluster_identifier
  node_type = "ra3.xlplus"
  cluster_type = "single-node"
  database_name = var.database_name
  master_username = var.master_username
  master_password = random_password.master.result
  cluster_subnet_group_name = aws_redshift_subnet_group.this.name
  vpc_security_group_ids = [var.redshift_sg_id]
  iam_roles = [var.iam_role_arn]
  encrypted = true
  publicly_accessible = false
  skip_final_snapshot = true
  lifecycle {
    ignore_changes = [master_password,]
  }

  tags = var.tags
}