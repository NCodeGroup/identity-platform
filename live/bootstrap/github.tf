# The repository already exists, and so do its rulesets, environments and variables; a new state adopts them instead of
# creating them, because GitHub refuses a second ruleset or variable of the same name.
locals {
  adopted_repository = var.adopt_existing_repository ? toset([var.github_repository]) : toset([])

  # GitHub's ID of each environment's branch policy, which only its API shows, as it does the rulesets' IDs below. They matter only
  # to a new state.
  adopted_policies = var.adopt_existing_repository ? { lab = 63518673, production = 63518674 } : {}

  adopted_variables = var.adopt_existing_repository ? toset([
    "AWS_PLAN_ROLE_ARN", "AWS_REGION", "TF_STATE_BUCKET", "TF_STATE_KMS_KEY_ARN",
  ]) : toset([])
}

import {
  for_each = local.adopted_repository

  to = module.repository.github_repository.this
  id = each.value
}

import {
  for_each = local.adopted_repository

  to = module.repository.github_repository_ruleset.default_branch
  id = "${each.value}:25365067"
}

import {
  for_each = local.adopted_repository

  to = module.repository.github_repository_ruleset.release_tags
  id = "${each.value}:25365066"
}

import {
  for_each = local.adopted_repository

  to = module.repository.github_actions_repository_permissions.this
  id = each.value
}

import {
  for_each = local.adopted_repository

  to = module.repository.github_workflow_repository_permissions.this
  id = each.value
}

import {
  for_each = local.adopted_repository

  to = module.repository.github_repository_vulnerability_alerts.this
  id = each.value
}

import {
  for_each = local.adopted_repository

  to = module.repository.github_repository_dependabot_security_updates.this
  id = each.value
}

import {
  for_each = local.adopted_policies

  to = module.repository.github_repository_environment.this[each.key]
  id = "${var.github_repository}:${each.key}"
}

import {
  for_each = local.adopted_policies

  to = module.repository.github_repository_environment_deployment_policy.default_branch[each.key]
  id = "${var.github_repository}:${each.key}:${each.value}"
}

import {
  for_each = local.adopted_policies

  to = module.repository.github_actions_environment_variable.this["${each.key}:AWS_ROLE_ARN"]
  id = "${var.github_repository}:${each.key}:AWS_ROLE_ARN"
}

import {
  for_each = local.adopted_variables

  to = module.repository.github_actions_variable.this[each.key]
  id = "${var.github_repository}:${each.key}"
}

# The owner's numeric ID, for GitHub's immutable OIDC subject.
data "github_organization" "owner" {
  name         = var.github_owner
  summary_only = true
}

locals {
  required_status_checks = [
    "build-and-test", "Code review pin", "Configuration scan", "Dependency review", "Markdown checks", "validate",
  ]
}

module "repository" {
  source = "git::https://github.com/NCodeGroup/identity-platform.git//modules/github-repository?ref=v0.4.0"

  name         = var.github_repository
  description  = "Infrastructure as code for the hosted NCode.Identity platform: OpenTofu components, Flux GitOps, and live environments."
  homepage_url = "https://${var.domain}"
  topics       = ["infrastructure-as-code", "opentofu", "kubernetes", "flux", "gitops", "oidc"]

  # NCode Review's action runs pnpm/action-setup, which no workflow here names.
  allowed_actions_patterns = ["opentofu/setup-opentofu@*", "pnpm/action-setup@*"]
  allow_auto_merge         = true

  required_approvals         = 1
  require_last_push_approval = true

  # 15368 is GitHub Actions: no other app can report these checks. The merge queue tests each pull request on the latest
  # default branch, so a branch needn't be up to date first.
  required_status_checks             = local.required_status_checks
  required_status_check_integrations = { for check in local.required_status_checks : check => 15368 }
  strict_required_status_checks      = false

  merge_queue = {
    max_entries_to_merge              = 1
    min_entries_to_merge_wait_minutes = 0
  }

  code_scanning_tools = {
    CodeQL = {
      alerts_threshold          = "errors_and_warnings"
      security_alerts_threshold = "all"
    }
  }

  variables = {
    AWS_REGION           = var.aws_region
    AWS_PLAN_ROLE_ARN    = module.github_oidc.role_arns["${var.name_prefix}-plan"]
    TF_STATE_BUCKET      = module.state_backend.bucket_name
    TF_STATE_KMS_KEY_ARN = module.state_backend.kms_key_arn
  }

  environments = {
    lab = {
      variables = {
        AWS_ROLE_ARN = module.github_oidc.role_arns["${var.name_prefix}-apply-lab"]
      }
    }
    production = {
      reviewers = var.github_reviewers
      variables = {
        AWS_ROLE_ARN = module.github_oidc.role_arns["${var.name_prefix}-apply-production"]
      }
    }
  }
}
