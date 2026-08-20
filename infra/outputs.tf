output "redshift_banker_arn" {
  value = module.iam.redshift_banker_arn
}

output "redshift_copy_role_arn" {
  value = module.iam.redshift_copy_role_arn
}

output "ec2_dagster_sg_id" {
  value = aws_security_group.ec2_dagster.id
}

output "redshift_sg_id" {
  value = aws_security_group.redshift.id
}

output "default_vpc_id" {
  value = data.aws_vpc.default.id
}

output "default_subnet_ids" {
  value = data.aws_subnets.default.ids
}

# infra/outputs.tf (root)
output "cluster_endpoint" {
  value = module.redshift.cluster_endpoint
}
output "secret_arn" {
  value = module.redshift.secret_arn
}
output "instance_id" {
  value = module.ec2_dagster.instance_id
}
output "public_ip" {
  value = module.ec2_dagster.public_ip
}