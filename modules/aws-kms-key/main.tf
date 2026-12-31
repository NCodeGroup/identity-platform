locals {
  tags = merge(var.tags, {
    component           = "aws-kms-key"
    role                = var.role
    data_classification = var.data_classification
    deletion_protection = tostring(var.deletion_protection)
  })
}

data "aws_partition" "current" {}

data "aws_caller_identity" "current" {}

# AWS's default key policy, written out so a test pins it: the account's IAM policies grant access to the key, so a
# role's IAM policy, such as the one aws-kms-roles-anywhere attaches, takes effect, and no principal is granted here.
data "aws_iam_policy_document" "key" {
  policy_id = "key-default-1"

  statement {
    sid       = "Enable IAM User Permissions"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }
}

resource "aws_kms_key" "this" {
  description             = var.description
  enable_key_rotation     = true
  deletion_window_in_days = var.deletion_window_in_days
  policy                  = data.aws_iam_policy_document.key.json
  tags                    = local.tags
}

resource "aws_kms_alias" "this" {
  name          = "alias/${var.alias}"
  target_key_id = aws_kms_key.this.key_id
}

# prevent_destroy can't take a variable, so a conditional guard blocks `tofu destroy` of the component while protected.
resource "terraform_data" "deletion_guard" {
  count = var.deletion_protection ? 1 : 0

  input = aws_kms_key.this.key_id

  lifecycle {
    prevent_destroy = true
  }
}
