mock_provider "aws" {
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/example-lab-external-secrets"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  name                        = "example-lab-external-secrets"
  workload_ca_certificate_pem = "-----BEGIN CERTIFICATE-----\nMIIB\n-----END CERTIFICATE-----"
  certificate_common_name     = "external-secrets"
  policy_json                 = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRole\",\"Resource\":\"arn:aws:iam::123456789012:role/example-lab-cell-1-secrets\"}]}"
}

run "creates_trust_anchor_role_and_profile" {
  command = plan

  assert {
    condition     = aws_rolesanywhere_trust_anchor.this.source[0].source_type == "CERTIFICATE_BUNDLE"
    error_message = "The trust anchor must trust the workload CA's certificate."
  }

  assert {
    condition     = aws_iam_role.this.max_session_duration == 3600 && aws_rolesanywhere_profile.this.duration_seconds == 3600
    error_message = "The role and the profile must default to one-hour sessions."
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
    ]) == ["external-secrets"]
    error_message = "The role must trust only the workload's certificate subject."
  }

  assert {
    condition = length([
      for c in data.aws_iam_policy_document.trust.statement[0].condition : c
      if c.variable == "aws:SourceArn" && c.test == "ArnEquals"
    ]) == 1
    error_message = "The role must be pinned to its trust anchor with aws:SourceArn."
  }
}

run "role_policy_is_the_given_policy" {
  command = plan

  assert {
    condition     = aws_iam_role_policy.this.policy == var.policy_json
    error_message = "The role must be allowed exactly policy_json."
  }
}

run "tags_merge_caller_tags" {
  command = plan

  variables {
    tags = { environment = "lab" }
  }

  assert {
    condition     = aws_iam_role.this.tags["environment"] == "lab" && aws_iam_role.this.tags["component"] == "aws-roles-anywhere-role" && aws_iam_role.this.tags["role"] == "workload-identity" && aws_iam_role.this.tags["data_classification"] == "restricted"
    error_message = "Caller tags must merge with the component's tags."
  }
}

run "tags_carry_the_purpose_and_classification" {
  command = plan

  variables {
    purpose             = "root-key-access"
    data_classification = "confidential"
  }

  assert {
    condition     = aws_iam_role.this.tags["role"] == "root-key-access" && aws_iam_role.this.tags["data_classification"] == "confidential" && aws_rolesanywhere_trust_anchor.this.tags["role"] == "root-key-access" && aws_rolesanywhere_profile.this.tags["data_classification"] == "confidential"
    error_message = "Every resource must carry the purpose as its role tag and the given data classification."
  }
}

run "rejects_an_uppercase_purpose" {
  command = plan

  variables {
    purpose = "Root-Key"
  }

  expect_failures = [var.purpose]
}

run "rejects_an_unknown_data_classification" {
  command = plan

  variables {
    data_classification = "secret"
  }

  expect_failures = [var.data_classification]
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

run "rejects_a_policy_that_is_not_json" {
  command = plan

  variables {
    policy_json = "allow everything"
  }

  expect_failures = [var.policy_json]
}

run "rejects_a_session_longer_than_an_hour" {
  command = plan

  variables {
    session_duration_seconds = 7200
  }

  expect_failures = [var.session_duration_seconds]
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

run "accepts_a_900_second_session" {
  command = plan

  variables {
    session_duration_seconds = 900
  }

  assert {
    condition     = aws_rolesanywhere_profile.this.duration_seconds == 900 && output.session_duration_seconds == 900 && aws_iam_role.this.max_session_duration == 3600
    error_message = "The profile must take the shortest duration and the role must stay at one hour."
  }
}

run "accepts_a_3600_second_session" {
  command = plan

  variables {
    session_duration_seconds = 3600
  }

  assert {
    condition     = aws_rolesanywhere_profile.this.duration_seconds == 3600 && output.session_duration_seconds == 3600 && aws_iam_role.this.max_session_duration == 3600
    error_message = "The profile and the role must both allow one-hour sessions."
  }
}

run "rejects_an_uppercase_name" {
  command = plan

  variables {
    name = "Example-Lab"
  }

  expect_failures = [var.name]
}
