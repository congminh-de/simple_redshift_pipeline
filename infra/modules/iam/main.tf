resource "aws_iam_user" "redshift_banker" {
  name = "redshift_banker"
  tags = { project = var.project_name }
}

data "aws_iam_policy_document" "redshift_banker" {
  statement {
    sid = "S3ProjectBucket"
    effect = "Allow"
    actions = ["s3:*"]
    resources = [var.bucket_arn, "${var.bucket_arn}/*"]
  }

  statement {
    sid = "RedshiftProject"
    effect = "Allow"
    actions = ["redshift:*"]
    resources = [
      "arn:aws:redshift:${var.region}:${var.account_id}:cluster:${var.project_name}-*",
      "arn:aws:redshift:${var.region}:${var.account_id}:*:${var.project_name}-*/*"
    ]
  }

  statement {
    sid = "EC2ReadOnly"
    effect = "Allow"
    actions = ["ec2:Describe*", "ec2:Get*"]
    resources = ["*"]
  }

  statement {
    sid = "EC2ManageTaggedResources"
    effect = "Allow"
    actions = ["ec2:*"]
    resources = ["*"]
    condition {
      test = "StringEquals"
      variable = "aws:ResourceTag/project"
      values = [var.project_name]
    }
  }

  statement {
    sid = "EC2CreateWithProjectTag"
    effect = "Allow"
    actions = [
      "ec2:RunInstances",
      "ec2:CreateSecurityGroup",
      "ec2:CreateTags",
      "ec2:CreateKeyPair",
      "ec2:ImportKeyPair",
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:AuthorizeSecurityGroupEgress",
      "ec2:RevokeSecurityGroupIngress",
      "ec2:RevokeSecurityGroupEgress"
    ]
    resources = ["*"]
    condition {
      test = "StringEquals"
      variable = "aws:RequestedRegion"
      values = [var.region]
    }
  }

  statement {
    sid = "PassRoleRedshiftCopy"
    effect = "Allow"
    actions = ["iam:PassRole"]
    resources = [aws_iam_role.redshift_copy_role.arn]
  }

  statement {
    sid = "STSIdentity"
    effect = "Allow"
    actions = ["sts:GetCallerIdentity"]
    resources = ["*"]
  }
}

resource "aws_iam_user_policy" "redshift_banker" {
  name = "${var.project_name}-redshift-banker-policy"
  user = aws_iam_user.redshift_banker.name
  policy = data.aws_iam_policy_document.redshift_banker.json
}

data "aws_iam_policy_document" "redshift_copy_trust" {
  statement {
    effect = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type = "Service"
      identifiers = ["redshift.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "redshift_copy_role" {
  name = "redshift-copy-role"
  assume_role_policy = data.aws_iam_policy_document.redshift_copy_trust.json
  tags = { project = var.project_name }
}

data "aws_iam_policy_document" "redshift_copy_s3" {
  statement {
    sid = "ReadRawPrefix"
    effect = "Allow"
    actions = ["s3:GetObject"]
    resources = ["${var.bucket_arn}/raw/*"]
  }
  statement {
    sid = "ListBucketRawPrefix"
    effect = "Allow"
    actions = ["s3:ListBucket"]
    resources = [var.bucket_arn]
    condition {
      test = "StringLike"
      variable = "s3:prefix"
      values = ["raw/*"]
    }
  }
}

resource "aws_iam_role_policy" "redshift_copy_role_s3" {
  name = "redshift-copy-s3-policy"
  role = aws_iam_role.redshift_copy_role.id
  policy = data.aws_iam_policy_document.redshift_copy_s3.json
}