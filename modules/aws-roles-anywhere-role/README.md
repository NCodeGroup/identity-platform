# aws-roles-anywhere-role

An AWS identity for a workload outside AWS whose cluster has no public service-account issuer, so web identity
federation can't reach it: the workload presents a client certificate signed by the cluster's workload CA and gets
short-lived credentials for a role through an IAM Roles Anywhere trust anchor and profile
([ADR-1560](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1560-a-pod-reaches-aws-through-web-identity-or-iam-roles-anywhere.md)).

- The trust anchor trusts the workload CA's public certificate (`workload_ca_certificate_pem`).
- The role trusts only this trust anchor and only a certificate whose common name is `certificate_common_name`.
- The role may do exactly what `policy_json` allows.
- Sessions last at most an hour.
- Every resource is tagged with `purpose` as its `role` and with `data_classification`.
- [`aws-kms-roles-anywhere`](../aws-kms-roles-anywhere) calls this component with a policy for one KMS key; other
  workloads call it directly, such as External Secrets Operator, whose policy only assumes the cells' reader roles,
  which the `aws-ssm-secrets` component makes.

## Usage

```hcl
data "aws_iam_policy_document" "external_secrets" {
  statement {
    actions   = ["sts:AssumeRole"]
    resources = ["arn:aws:iam::123456789012:role/example-lab-cell-1-secrets"]
  }
}

module "external_secrets_identity" {
  source = "git::https://github.com/NCodeGroup/identity-platform.git//modules/aws-roles-anywhere-role?ref=<version>"

  name                        = "example-lab-external-secrets"
  workload_ca_certificate_pem = var.workload_ca_certificate_pem
  certificate_common_name     = "external-secrets"
  policy_json                 = data.aws_iam_policy_document.external_secrets.json
}
```

<!-- BEGIN_TF_DOCS -->
<!-- prettier-ignore-start -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.13.0 |
| aws | >= 6.0, < 7.0 |

## Providers

| Name | Version |
| ---- | ------- |
| aws | >= 6.0, < 7.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_rolesanywhere_profile.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/rolesanywhere_profile) | resource |
| [aws_rolesanywhere_trust_anchor.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/rolesanywhere_trust_anchor) | resource |
| [aws_iam_policy_document.trust](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| certificate\_common\_name | Common name (CN) of the workload's client certificate. Only a certificate with this subject can assume the role. | `string` | n/a | yes |
| name | Name of the IAM role, the Roles Anywhere trust anchor, and the Roles Anywhere profile (for example `example-lab-external-secrets`). | `string` | n/a | yes |
| policy\_json | IAM policy of the role: everything the workload may do. | `string` | n/a | yes |
| workload\_ca\_certificate\_pem | PEM of the public certificate of the CA that signs the workload's client certificate. The trust anchor trusts exactly this CA. | `string` | n/a | yes |
| data\_classification | Classification of the data the role reaches, used as the `data_classification` tag of every resource. | `string` | `"restricted"` | no |
| purpose | Purpose of the role, used as the `role` tag of every resource (for example `root-key-access`). | `string` | `"workload-identity"` | no |
| session\_duration\_seconds | Lifetime of the credentials the Roles Anywhere profile issues (900-3600 seconds); the role itself allows sessions up to 3600 seconds. | `number` | `3600` | no |
| tags | Tags applied to every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| profile\_arn | ARN of the Roles Anywhere profile. |
| role\_arn | ARN of the IAM role the workload assumes. |
| session\_duration\_seconds | Lifetime, in seconds, of the credentials the Roles Anywhere profile issues. |
| trust\_anchor\_arn | ARN of the Roles Anywhere trust anchor. |
<!-- prettier-ignore-end -->
<!-- END_TF_DOCS -->
