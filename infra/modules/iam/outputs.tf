output "redshift_banker_arn" { value = aws_iam_user.redshift_banker.arn }
output "redshift_banker_name" { value = aws_iam_user.redshift_banker.name }
output "redshift_copy_role_arn" { value = aws_iam_role.redshift_copy_role.arn }