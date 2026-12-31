# aws-kms-roles-anywhere

The AWS side of a cluster's access to a KMS root key, for a cluster whose service-account issuer is not public (so web
identity federation can't reach it). A workload that presents a client certificate signed by the cluster's workload CA
gets short-lived credentials through an IAM Roles Anywhere trust anchor and profile, for a role that can only
`kms:Encrypt` and `kms:Decrypt` with one key.

- The trust anchor trusts the workload CA's public certificate (`workload_ca_certificate_pem`), which the operator
  copies out of the cluster's cert-manager CA.
- The role trusts only this trust anchor and only a certificate whose common name is `certificate_common_name`
  (default `ncode-identity-host`).
- The role's policy allows `kms:Encrypt` and `kms:Decrypt` on `key_arn` only, and only when every request carries
  just the `ncode-identity:root-context` encryption-context key.
- The key is not created here: create it with [`aws-kms-key`](../aws-kms-key) (role `secret-protection`, deletion
  protection on) and pass its ARN. Its deletion guard stays with the key, and its key policy lets IAM policies grant
  access, so the role's policy alone decides what the workload may do with the key.
- The outputs are the `ncode-identity-host` chart's trust anchor, profile and role ARN values.

## Usage

```hcl
module "root_key" {
  source = "git::https://github.com/NCodeGroup/identity-platform.git//modules/aws-kms-key?ref=<version>"

  alias       = "example-lab-root"
  description = "Root key of the key hierarchy that protects stored secrets."
  role        = "secret-protection"
}

module "root_key_access" {
  source = "git::https://github.com/NCodeGroup/identity-platform.git//modules/aws-kms-roles-anywhere?ref=<version>"

  name                        = "example-lab-root-key"
  key_arn                     = module.root_key.key_arn
  workload_ca_certificate_pem = var.workload_ca_certificate_pem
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
| [aws_iam_policy_document.key_use](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.trust](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| key\_arn | ARN of the KMS key the workload may use, and nothing else. | `string` | n/a | yes |
| name | Name of the IAM role, the Roles Anywhere trust anchor, and the Roles Anywhere profile (for example `ncode-identity-lab-root-key`). | `string` | n/a | yes |
| workload\_ca\_certificate\_pem | PEM of the public certificate of the CA that signs the workload's client certificate. The trust anchor trusts exactly this CA. | `string` | n/a | yes |
| certificate\_common\_name | Common name (CN) of the workload's client certificate. Only a certificate with this subject can assume the role. | `string` | `"ncode-identity-host"` | no |
| data\_classification | Classification of the data the key protects. | `string` | `"restricted"` | no |
| encryption\_context\_key | The one encryption-context key every request must carry; the role's policy allows a request only when its encryption context carries just this key. | `string` | `"ncode-identity:root-context"` | no |
| session\_duration\_seconds | Lifetime of the credentials the Roles Anywhere profile issues (900-3600 seconds); the role itself allows sessions up to 3600 seconds. | `number` | `3600` | no |
| tags | Tags applied to every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| profile\_arn | ARN of the Roles Anywhere profile. |
| role\_arn | ARN of the IAM role the workload assumes. |
| trust\_anchor\_arn | ARN of the Roles Anywhere trust anchor. |
<!-- prettier-ignore-end -->
<!-- END_TF_DOCS -->
