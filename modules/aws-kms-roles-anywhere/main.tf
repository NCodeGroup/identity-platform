locals {
  tags = merge(var.tags, {
    component           = "aws-kms-roles-anywhere"
    role                = "root-key-access"
    data_classification = var.data_classification
  })
}

resource "aws_rolesanywhere_trust_anchor" "this" {
  name    = var.name
  enabled = true
  tags    = local.tags

  source {
    source_type = "CERTIFICATE_BUNDLE"

    source_data {
      x509_certificate_data = var.workload_ca_certificate_pem
    }
  }
}

data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession", "sts:SetSourceIdentity"]

    principals {
      type        = "Service"
      identifiers = ["rolesanywhere.amazonaws.com"]
    }

    # Pins the role to this trust anchor, so no other anchor in the account can assume it.
    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_rolesanywhere_trust_anchor.this.arn]
    }

    # The CA signs more than one workload certificate, so the subject picks the one workload that may assume the role.
    condition {
      test     = "StringEquals"
      variable = "aws:PrincipalTag/x509Subject/CN"
      values   = [var.certificate_common_name]
    }
  }
}

data "aws_iam_policy_document" "key_use" {
  statement {
    actions   = ["kms:Encrypt", "kms:Decrypt"]
    resources = [var.key_arn]

    # ForAllValues is also true when the request carries no context, so a Null check requires the context to be present.
    condition {
      test     = "Null"
      variable = "kms:EncryptionContextKeys"
      values   = ["false"]
    }

    # With the context present, it may carry no key but the host's root context key.
    condition {
      test     = "ForAllValues:StringEquals"
      variable = "kms:EncryptionContextKeys"
      values   = [var.encryption_context_key]
    }
  }
}

resource "aws_iam_role" "this" {
  name                 = var.name
  description          = "Lets the workload that holds a certificate for ${var.certificate_common_name} use one KMS key through IAM Roles Anywhere."
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = var.session_duration_seconds
  tags                 = local.tags
}

resource "aws_iam_role_policy" "this" {
  name   = var.name
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.key_use.json
}

resource "aws_rolesanywhere_profile" "this" {
  name             = var.name
  enabled          = true
  role_arns        = [aws_iam_role.this.arn]
  duration_seconds = var.session_duration_seconds
  tags             = local.tags
}
