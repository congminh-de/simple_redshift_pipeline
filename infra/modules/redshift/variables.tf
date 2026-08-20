variable "cluster_identifier" { type = string }
variable "database_name" {
  type = string
  default = "banking"
}
variable "master_username" {
  type = string
  default = "master_admin"
}
variable "redshift_sg_id" { type = string } 
variable "subnet_ids" { type = list(string) }
variable "iam_role_arn" { type = string }
variable "tags" { type = map(string) }