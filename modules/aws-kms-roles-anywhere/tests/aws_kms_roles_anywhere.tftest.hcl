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
    condition     = aws_rolesanywhere_trust_anchor.this.source[0].source_type == "CERTIFICATE_BUNDLE"
    error_message = "The trust anchor must trust the workload CA's certificate."
  }

  assert {
    condition     = aws_iam_role.this.name == "example-lab-root-key" && aws_iam_role.this.max_session_duration == 3600
    error_message = "The role must be named for the deployment and default to one-hour sessions."
  }

  assert {
    condition     = aws_rolesanywhere_profile.this.duration_seconds == 3600
    error_message = "The profile must issue one-hour credentials by default."
  }
}

run "trust_is_pinned_to_the_anchor_and_certificate_subject" {
  command = plan

  assert {
    condition     = toset(data.aws_iam_policy_document.trust.statement[0].actions) == toset(["sts:AssumeRole", "sts:TagSession", "sts:SetSourceIdentity"])
    error_message = "The trust policy must allow exactly AssumeRole, TagSession, and SetSourceIdentity."
  }

  assert {
    condition = flatten([
      for c in data.aws_iam_policy_document.trust.statement[0].condition : c.values
      if c.variable == "aws:PrincipalTag/x509Subject/CN" && c.test == "StringEquals"
    ]) == ["ncode-identity-host"]
    error_message = "The role must trust only the host's certificate subject."
  }

  assert {
    condition = length([
      for c in data.aws_iam_policy_document.trust.statement[0].condition : c
      if c.variable == "aws:SourceArn" && c.test == "ArnEquals"
    ]) == 1
    error_message = "The role must be pinned to its trust anchor with aws:SourceArn."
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

run "tags_merge_caller_tags" {
  command = plan

  variables {
    tags = { environment = "lab" }
  }

  assert {
    condition     = aws_iam_role.this.tags["environment"] == "lab" && aws_iam_role.this.tags["component"] == "aws-kms-roles-anywhere" && aws_iam_role.this.tags["data_classification"] == "restricted"
    error_message = "Caller tags must merge with the component's tags."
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
    condition     = aws_rolesanywhere_profile.this.duration_seconds == 900 && aws_iam_role.this.max_session_duration == 3600
    error_message = "The profile must take the shortest duration and the role must stay at one hour."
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
