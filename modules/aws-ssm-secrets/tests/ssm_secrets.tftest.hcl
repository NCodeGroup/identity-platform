mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "us-west-2"
    }
  }

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }

  mock_resource "aws_kms_key" {
    defaults = {
      arn = "arn:aws:kms:us-west-2:123456789012:key/1234abcd-12ab-34cd-56ef-1234567890ab"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

mock_provider "random" {}

variables {
  name                  = "example-lab-cell-1-secrets"
  prefix                = "/example-platform/lab/cells/cell-1"
  reader_principal_arns = ["arn:aws:iam::123456789012:role/example-lab-external-secrets"]
  generated_secrets = {
    "valkey/password" = {}
  }
  tags = {
    environment = "lab"
  }
}

run "reader_role_trusts_only_the_listed_principals" {
  command = plan

  assert {
    condition     = toset(flatten([for p in data.aws_iam_policy_document.trust.statement[0].principals : p.identifiers])) == toset(["arn:aws:iam::123456789012:role/example-lab-external-secrets"])
    error_message = "Only reader_principal_arns may assume the reader role."
  }

  assert {
    condition     = data.aws_iam_policy_document.trust.statement[0].actions == toset(["sts:AssumeRole"])
    error_message = "The reader role must allow only sts:AssumeRole."
  }
}

run "reader_reads_only_its_prefix" {
  command = plan

  assert {
    condition     = data.aws_iam_policy_document.read.statement[0].resources == toset(["arn:aws:ssm:us-west-2:123456789012:parameter/example-platform/lab/cells/cell-1", "arn:aws:ssm:us-west-2:123456789012:parameter/example-platform/lab/cells/cell-1/*"])
    error_message = "The reader must reach only the parameters under its prefix."
  }

  assert {
    condition     = data.aws_iam_policy_document.read.statement[0].actions == toset(["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath"])
    error_message = "The reader must only read parameters."
  }
}

run "reader_decrypts_only_its_prefix_through_ssm" {
  command = plan

  assert {
    condition     = data.aws_iam_policy_document.read.statement[1].actions == toset(["kms:Decrypt"]) && data.aws_iam_policy_document.read.statement[1].resources == toset(["arn:aws:kms:us-west-2:123456789012:key/1234abcd-12ab-34cd-56ef-1234567890ab"])
    error_message = "The reader must only decrypt with its own key."
  }

  assert {
    condition = flatten([
      for c in data.aws_iam_policy_document.read.statement[1].condition : c.values
      if c.variable == "kms:EncryptionContext:PARAMETER_ARN"
    ]) == ["arn:aws:ssm:us-west-2:123456789012:parameter/example-platform/lab/cells/cell-1/*"]
    error_message = "The key must decrypt only parameters under the prefix."
  }

  assert {
    condition = flatten([
      for c in data.aws_iam_policy_document.read.statement[1].condition : c.values
      if c.variable == "kms:ViaService"
    ]) == ["ssm.us-west-2.amazonaws.com"]
    error_message = "The key must decrypt only through Parameter Store."
  }
}

run "generated_secrets_are_write_only_secure_strings" {
  command = plan

  assert {
    condition     = aws_ssm_parameter.generated["valkey/password"].name == "/example-platform/lab/cells/cell-1/valkey/password" && aws_ssm_parameter.generated["valkey/password"].type == "SecureString"
    error_message = "Each generated secret must be a SecureString under the prefix."
  }

  assert {
    condition     = aws_ssm_parameter.generated["valkey/password"].key_id == "arn:aws:kms:us-west-2:123456789012:key/1234abcd-12ab-34cd-56ef-1234567890ab" && aws_ssm_parameter.generated["valkey/password"].value_wo_version == 1
    error_message = "Each generated secret must be encrypted with the prefix's key and written once per version."
  }
}

run "key_rotates_and_is_protected" {
  command = plan

  assert {
    condition     = module.key.alias_name == "alias/example-lab-cell-1-secrets"
    error_message = "The key must be aliased with the reader's name."
  }

  assert {
    condition     = aws_iam_role.reader.tags["component"] == "aws-ssm-secrets" && aws_iam_role.reader.tags["environment"] == "lab" && aws_iam_role.reader.tags["deletion_protection"] == "true"
    error_message = "Component tags must merge over the caller's tags."
  }
}

run "rejects_a_trailing_slash" {
  command = plan

  variables {
    prefix = "/example-platform/lab/"
  }

  expect_failures = [var.prefix]
}

run "rejects_no_reader" {
  command = plan

  variables {
    reader_principal_arns = []
  }

  expect_failures = [var.reader_principal_arns]
}

run "rejects_a_short_secret" {
  command = plan

  variables {
    generated_secrets = {
      "valkey/password" = { length = 8 }
    }
  }

  expect_failures = [var.generated_secrets]
}

run "protection_can_be_turned_off" {
  command = plan

  variables {
    deletion_protection = false
  }

  assert {
    condition     = aws_iam_role.reader.tags["deletion_protection"] == "false"
    error_message = "A disposable prefix's resources must be tagged as unprotected."
  }
}

run "rejects_an_uppercase_name" {
  command = plan

  variables {
    name = "Example-Lab"
  }

  expect_failures = [var.name]
}

run "rejects_a_deletion_window_of_6_days" {
  command = plan

  variables {
    deletion_window_in_days = 6
  }

  expect_failures = [var.deletion_window_in_days]
}

run "rejects_a_deletion_window_of_31_days" {
  command = plan

  variables {
    deletion_window_in_days = 31
  }

  expect_failures = [var.deletion_window_in_days]
}
