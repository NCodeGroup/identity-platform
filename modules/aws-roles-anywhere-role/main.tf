locals {
  tags = merge(var.tags, {
    component           = "aws-roles-anywhere-role"
    role                = var.purpose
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

resource "aws_iam_role" "this" {
  name                 = var.name
  description          = "The identity of the workload that holds a certificate for ${var.certificate_common_name}, through IAM Roles Anywhere."
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
  tags                 = local.tags
}

resource "aws_iam_role_policy" "this" {
  name   = var.name
  role   = aws_iam_role.this.id
  policy = var.policy_json
}

resource "aws_rolesanywhere_profile" "this" {
  name             = var.name
  enabled          = true
  role_arns        = [aws_iam_role.this.arn]
  duration_seconds = var.session_duration_seconds
  tags             = local.tags
}
