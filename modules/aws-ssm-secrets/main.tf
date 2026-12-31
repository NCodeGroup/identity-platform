locals {
  tags = merge(var.tags, {
    component           = "aws-ssm-secrets"
    role                = "cluster-secrets"
    data_classification = "restricted"
    deletion_protection = tostring(var.deletion_protection)
  })

  parameter_arn = "arn:${data.aws_partition.current.partition}:ssm:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:parameter${var.prefix}"
}

data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

module "key" {
  source = "../aws-kms-key"

  alias                   = var.name
  description             = "Encrypts the SecureString parameters under ${var.prefix}."
  role                    = "cluster-secrets"
  deletion_window_in_days = var.deletion_window_in_days
  deletion_protection     = var.deletion_protection
  tags                    = var.tags
}

data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = var.reader_principal_arns
    }
  }
}

data "aws_iam_policy_document" "read" {
  statement {
    sid       = "ReadParameters"
    actions   = ["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath"]
    resources = [local.parameter_arn, "${local.parameter_arn}/*"]
  }

  statement {
    sid       = "DecryptParameters"
    actions   = ["kms:Decrypt"]
    resources = [module.key.key_arn]

    # Parameter Store names the parameter in the encryption context, so the key decrypts nothing outside the prefix.
    condition {
      test     = "StringLike"
      variable = "kms:EncryptionContext:PARAMETER_ARN"
      values   = ["${local.parameter_arn}/*"]
    }

    condition {
      test     = "StringEquals"
      variable = "kms:ViaService"
      values   = ["ssm.${data.aws_region.current.region}.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "reader" {
  name                 = var.name
  description          = "Reads the secrets under ${var.prefix}, for External Secrets Operator."
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
  tags                 = local.tags
}

resource "aws_iam_role_policy" "reader" {
  name   = var.name
  role   = aws_iam_role.reader.id
  policy = data.aws_iam_policy_document.read.json
}

ephemeral "random_password" "generated" {
  for_each = var.generated_secrets

  length  = each.value.length
  special = each.value.special
}

resource "aws_ssm_parameter" "generated" {
  for_each = var.generated_secrets

  name             = "${var.prefix}/${each.key}"
  type             = "SecureString"
  tier             = "Standard"
  key_id           = module.key.key_arn
  value_wo         = ephemeral.random_password.generated[each.key].result
  value_wo_version = each.value.version
  tags             = local.tags
}
