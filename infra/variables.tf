variable "aws_region" {
  type = string
  default = "ap-southeast-1"
}

variable "aws_profile" {
  type = string
  description = "AWS CLI profile dùng để bootstrap (sgx_trader), không dùng sau khi có redshift_banker"
}

variable "project_name" {
  type = string
  default = "aws-bank"
}

variable "bucket_name" {
  type = string
  default = "bank-transactions-405898738889-ap-southeast-1-an"
}

variable "allowed_ssh_cidr" {
  type = string
  description = "IP cá nhân /32 để SSH vào EC2 Dagster"
}