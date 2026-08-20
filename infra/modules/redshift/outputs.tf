output "cluster_endpoint" { value = aws_redshift_cluster.banking.endpoint }
output "cluster_id" { value = aws_redshift_cluster.banking.id }
output "secret_arn" { value = aws_secretsmanager_secret.redshift_master.arn }