mock_provider "aws" {
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/example-lab-root-key"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  name                        = "example-lab-root-key"
  key_arn                     = "arn:aws:kms:us-east-1:123456789012:key/1234abcd-12ab-34cd-56ef-1234567890ab"
  workload_ca_certificate_pem = "-----BEGIN CERTIFICATE-----\nMIIB\n-----END CERTIFICATE-----"
}

run "creates_trust_anchor_role_and_profile" {
  command = plan

  assert {
    condition     = output.role_arn == "arn:aws:iam::123456789012:role/example-lab-root-key" && output.trust_anchor_arn != null && output.profile_arn != null
    error_message = "The component must output the trust anchor, profile and role ARNs of its aws-roles-anywhere-role."
  }
}

run "key_use_is_limited_to_one_key_and_the_root_context" {
  command = plan

  assert {
    condition     = toset(data.aws_iam_policy_document.key_use.statement[0].actions) == toset(["kms:Encrypt", "kms:Decrypt"])
    error_message = "The role must be able to encrypt and decrypt only."
  }

  assert {
    condition     = data.aws_iam_policy_document.key_use.statement[0].resources == toset([var.key_arn])
    error_message = "The role must reach only the root key."
  }

  assert {
    condition = flatten([
      for c in data.aws_iam_policy_document.key_use.statement[0].condition : c.values
      if c.variable == "kms:EncryptionContextKeys" && c.test == "ForAllValues:StringEquals"
    ]) == ["ncode-identity:root-context"]
    error_message = "Every request must be limited to the root encryption-context key."
  }

  assert {
    condition = flatten([
      for c in data.aws_iam_policy_document.key_use.statement[0].condition : c.values
      if c.variable == "kms:EncryptionContextKeys" && c.test == "Null"
    ]) == ["false"]
    error_message = "A request without an encryption context must be denied."
  }
}

run "rejects_an_alias_instead_of_a_key_arn" {
  command = plan

  variables {
    key_arn = "arn:aws:kms:us-east-1:123456789012:alias/example"
  }

  expect_failures = [var.key_arn]
}

run "rejects_a_non_certificate_ca" {
  command = plan

  variables {
    workload_ca_certificate_pem = "not a certificate"
  }

  expect_failures = [var.workload_ca_certificate_pem]
}

run "rejects_a_wildcard_common_name" {
  command = plan

  variables {
    certificate_common_name = "*"
  }

  expect_failures = [var.certificate_common_name]
}

run "rejects_a_session_longer_than_an_hour" {
  command = plan

  variables {
    session_duration_seconds = 7200
  }

  expect_failures = [var.session_duration_seconds]
}

run "accepts_the_session_duration_edges" {
  command = plan

  variables {
    session_duration_seconds = 900
  }

  assert {
    condition     = module.role.session_duration_seconds == 900
    error_message = "A 900-second session must reach the profile of the component's aws-roles-anywhere-role."
  }
}

run "rejects_a_session_shorter_than_900_seconds" {
  command = plan

  variables {
    session_duration_seconds = 899
  }

  expect_failures = [var.session_duration_seconds]
}

run "rejects_a_session_of_3601_seconds" {
  command = plan

  variables {
    session_duration_seconds = 3601
  }

  expect_failures = [var.session_duration_seconds]
}

run "rejects_an_uppercase_name" {
  command = plan

  variables {
    name = "Example-Lab"
  }

  expect_failures = [var.name]
}

run "rejects_an_invalid_encryption_context_key" {
  command = plan

  variables {
    encryption_context_key = "not valid!"
  }

  expect_failures = [var.encryption_context_key]
}

run "rejects_an_unknown_data_classification" {
  command = plan

  variables {
    data_classification = "secret"
  }

  expect_failures = [var.data_classification]
}
