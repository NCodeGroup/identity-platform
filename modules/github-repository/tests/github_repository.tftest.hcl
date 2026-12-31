mock_provider "github" {
  mock_data "github_user" {
    defaults = {
      id = "1234567"
    }
  }
}

variables {
  name                     = "example-infra"
  description              = "Example infrastructure"
  homepage_url             = "https://example.com"
  topics                   = ["opentofu"]
  allowed_actions_patterns = ["opentofu/setup-opentofu@*"]
  environments = {
    lab = {
      variables = {
        AWS_ROLE_ARN = "arn:aws:iam::123456789012:role/example-apply-lab"
      }
    }
    production = {
      reviewers = ["example-owner"]
    }
  }
  variables = {
    AWS_REGION = "us-west-2"
  }
}

run "repository_is_hardened" {
  command = plan

  assert {
    condition = (
      !github_repository.this.allow_merge_commit &&
      github_repository.this.allow_squash_merge &&
      !github_repository.this.allow_rebase_merge &&
      !github_repository.this.has_wiki &&
      github_repository.this.delete_branch_on_merge
    )
    error_message = "Only squash merges, no wiki, and head branches deleted after merge."
  }

  assert {
    condition     = github_actions_repository_permissions.this.sha_pinning_required && github_actions_repository_permissions.this.allowed_actions == "selected"
    error_message = "Actions must be allow-listed and pinned to full commit SHAs."
  }

  assert {
    condition     = github_workflow_repository_permissions.this.default_workflow_permissions == "read" && !github_workflow_repository_permissions.this.can_approve_pull_request_reviews
    error_message = "Workflows get a read-only token and can't approve pull requests."
  }

  assert {
    condition     = github_repository.this.archive_on_destroy && length(terraform_data.deletion_guard) == 1
    error_message = "The repository must be protected from deletion by default."
  }
}

run "environments_deploy_only_from_main" {
  command = plan

  assert {
    condition     = toset(keys(github_repository_environment.this)) == toset(["lab", "production"])
    error_message = "One environment per entry."
  }

  assert {
    condition     = alltrue([for p in values(github_repository_environment_deployment_policy.default_branch) : p.branch_pattern == "main"])
    error_message = "Only the default branch may deploy."
  }

  assert {
    condition     = length(github_repository_environment.this["production"].reviewers) == 1 && length(github_repository_environment.this["lab"].reviewers) == 0
    error_message = "Reviewers apply only where configured."
  }

  assert {
    condition     = github_actions_environment_variable.this["lab:AWS_ROLE_ARN"].environment == "lab"
    error_message = "Environment variables must be scoped to their environment."
  }
}

run "release_tags_are_immutable" {
  command = plan

  assert {
    condition     = github_repository_ruleset.release_tags.rules[0].deletion && github_repository_ruleset.release_tags.rules[0].update
    error_message = "Release tags can't be deleted or moved."
  }
}

run "auto_merge_is_opt_in" {
  command = plan

  assert {
    condition     = !github_repository.this.allow_auto_merge
    error_message = "Auto-merge must be off unless allow_auto_merge is set."
  }
}

run "auto_merge_can_be_enabled" {
  command = plan

  variables {
    allow_auto_merge = true
  }

  assert {
    condition     = github_repository.this.allow_auto_merge
    error_message = "allow_auto_merge must turn on the repository's auto-merge."
  }
}

run "code_scanning_is_opt_in" {
  command = plan

  assert {
    condition     = length(github_repository_ruleset.default_branch.rules[0].required_code_scanning) == 0
    error_message = "The default branch ruleset must have no code scanning rule unless code_scanning_tools names a tool."
  }
}

run "code_scanning_blocks_new_alerts" {
  command = plan

  variables {
    code_scanning_tools = {
      CodeQL = {
        alerts_threshold          = "errors_and_warnings"
        security_alerts_threshold = "all"
      }
    }
  }

  assert {
    condition = [
      for t in github_repository_ruleset.default_branch.rules[0].required_code_scanning[0].required_code_scanning_tool :
      "${t.tool}:${t.alerts_threshold}:${t.security_alerts_threshold}"
    ] == ["CodeQL:errors_and_warnings:all"]
    error_message = "code_scanning_tools must block a pull request that adds an alert at the tool's thresholds."
  }
}

run "rejects_an_unknown_alerts_threshold" {
  command = plan

  variables {
    code_scanning_tools = {
      CodeQL = {
        alerts_threshold          = "warnings"
        security_alerts_threshold = "all"
      }
    }
  }

  expect_failures = [var.code_scanning_tools]
}

run "merge_queue_and_review_rules_are_opt_in" {
  command = plan

  variables {
    required_status_checks = ["validate"]
  }

  assert {
    condition     = length(github_repository_ruleset.default_branch.rules[0].merge_queue) == 0
    error_message = "The default branch ruleset must have no merge queue unless merge_queue is set."
  }

  assert {
    condition     = !github_repository_ruleset.default_branch.rules[0].pull_request[0].require_last_push_approval
    error_message = "The last push must need no other approver unless require_last_push_approval is set."
  }

  assert {
    condition = (
      github_repository_ruleset.default_branch.rules[0].required_status_checks[0].strict_required_status_checks_policy &&
      alltrue([for c in github_repository_ruleset.default_branch.rules[0].required_status_checks[0].required_check : c.integration_id == null])
    )
    error_message = "Required checks must need an up-to-date branch and accept any app unless the inputs say otherwise."
  }
}

run "merge_queue_and_review_rules_can_be_set" {
  command = plan

  variables {
    required_approvals                 = 1
    require_last_push_approval         = true
    required_status_checks             = ["build-and-test", "validate"]
    required_status_check_integrations = { "build-and-test" = 15368 }
    strict_required_status_checks      = false
    merge_queue                        = { max_entries_to_merge = 5 }
  }

  assert {
    condition = [
      for q in github_repository_ruleset.default_branch.rules[0].merge_queue :
      "${q.merge_method}:${q.grouping_strategy}:${q.max_entries_to_merge}"
    ] == ["SQUASH:ALLGREEN:5"]
    error_message = "merge_queue must add a squash merge queue whose groups need all green."
  }

  assert {
    condition = (
      github_repository_ruleset.default_branch.rules[0].pull_request[0].require_last_push_approval &&
      github_repository_ruleset.default_branch.rules[0].pull_request[0].required_approving_review_count == 1
    )
    error_message = "require_last_push_approval must require the last push to be approved by someone else."
  }

  assert {
    condition     = !github_repository_ruleset.default_branch.rules[0].required_status_checks[0].strict_required_status_checks_policy
    error_message = "strict_required_status_checks = false must let a pull request merge without being up to date."
  }

  assert {
    condition = toset([
      for c in github_repository_ruleset.default_branch.rules[0].required_status_checks[0].required_check :
      "${c.context}:${c.integration_id == null ? "any" : tostring(c.integration_id)}"
    ]) == toset(["build-and-test:15368", "validate:any"])
    error_message = "required_status_check_integrations must pin only the checks it names to their app."
  }
}

run "rejects_an_integration_for_a_check_not_required" {
  command = plan

  variables {
    required_status_checks             = ["validate"]
    required_status_check_integrations = { "build-and-test" = 15368 }
  }

  expect_failures = [var.required_status_check_integrations]
}

run "rejects_an_unknown_grouping_strategy" {
  command = plan

  variables {
    merge_queue = { grouping_strategy = "ALL" }
  }

  expect_failures = [var.merge_queue]
}
