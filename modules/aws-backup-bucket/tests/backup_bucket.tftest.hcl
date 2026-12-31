mock_provider "aws" {}

variables {
  bucket_name = "example-backups"
}

run "bucket_is_locked_in_compliance_mode" {
  command = plan

  assert {
    condition     = aws_s3_bucket.this.object_lock_enabled
    error_message = "Backup bucket must enable Object Lock."
  }

  assert {
    condition     = aws_s3_bucket_object_lock_configuration.this.rule[0].default_retention[0].mode == "COMPLIANCE"
    error_message = "Backups must be locked in compliance mode so no credential can delete them early."
  }

  assert {
    condition     = aws_s3_bucket_object_lock_configuration.this.rule[0].default_retention[0].days == 14
    error_message = "Default retention must follow default_retention_days."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.restrict_public_buckets
    error_message = "Backup bucket must block public access."
  }
}

run "protection_follows_variable" {
  command = plan

  variables {
    deletion_protection = false
  }

  assert {
    condition     = length(terraform_data.deletion_guard) == 0 && aws_s3_bucket.this.force_destroy
    error_message = "Disposable environments must be destroyable."
  }
}

run "backups_expire_when_their_retention_ends" {
  command = plan

  assert {
    condition     = one([for r in aws_s3_bucket_lifecycle_configuration.this.rule : r.expiration[0].days if r.id == "expire-backups"]) == 14
    error_message = "Each backup must be deleted once its retention ends."
  }

  assert {
    condition     = alltrue([for r in aws_s3_bucket_lifecycle_configuration.this.rule : length(r.transition) == 0])
    error_message = "No backup may be moved to an archive tier, which would keep a copy past the bound."
  }

  assert {
    condition     = one([for r in aws_s3_bucket_lifecycle_configuration.this.rule : r.noncurrent_version_expiration[0].noncurrent_days if r.id == "expire-backups"]) == 1
    error_message = "An expired backup's version must be deleted a day after it expires."
  }
}

run "expiration_follows_retention" {
  command = plan

  variables {
    default_retention_days = 7
  }

  assert {
    condition     = one([for r in aws_s3_bucket_lifecycle_configuration.this.rule : r.expiration[0].days if r.id == "expire-backups"]) == 7 && aws_s3_bucket_object_lock_configuration.this.rule[0].default_retention[0].days == 7
    error_message = "The lock and the expiration must follow default_retention_days together."
  }
}

run "writer_cannot_lengthen_retention" {
  command = plan

  assert {
    condition     = data.aws_iam_policy_document.writer.statement[0].actions == toset(["s3:PutObject", "s3:AbortMultipartUpload"])
    error_message = "The writer must only add objects, never read, delete or lengthen their retention."
  }

  assert {
    condition     = data.aws_iam_policy_document.writer.statement[0].resources == toset(["${aws_s3_bucket.this.arn}/daily/*"])
    error_message = "The writer must reach only the prefix."
  }
}

run "rejects_a_nested_prefix" {
  command = plan

  variables {
    prefix = "a/b/"
  }

  expect_failures = [var.prefix]
}
