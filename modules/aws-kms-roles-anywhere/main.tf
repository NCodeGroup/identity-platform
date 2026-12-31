# The role may encrypt and decrypt with one key, and only when the request's encryption context carries just the
# root context key.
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

# The trust anchor, the role's trust policy and the profile come from aws-roles-anywhere-role, so the Roles Anywhere
# trust is written once.
module "role" {
  source = "../aws-roles-anywhere-role"

  name                        = var.name
  workload_ca_certificate_pem = var.workload_ca_certificate_pem
  certificate_common_name     = var.certificate_common_name
  policy_json                 = data.aws_iam_policy_document.key_use.json
  session_duration_seconds    = var.session_duration_seconds
  purpose                     = "root-key-access"
  data_classification         = var.data_classification
  tags                        = var.tags
}
