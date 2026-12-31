# aws-ssm-secrets

The AWS side of one cell's, or one cluster's, secrets: a Parameter Store path of its own, a customer-managed KMS key of
its own, and the role a cluster's External Secrets Operator assumes to read them
([ADR-1526](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1526-the-platforms-cluster-secrets-reach-each-cluster-from-aws-parameter-store-through-external-secrets-operator.md)).

- **Its own key:** an [`aws-kms-key`](../aws-kms-key) instance, aliased `name`, encrypts every parameter under
  `prefix`; it rotates yearly and waits 30 days before deletion.
- **A reader that reads only its prefix:** the reader role, which only `reader_principal_arns` may assume, can get the
  parameters under `prefix` and decrypt with the key only through Parameter Store, and only for a parameter under
  `prefix`.
- **Generated secrets stay out of state:** each entry of `generated_secrets` is a random value OpenTofu generates in an
  ephemeral resource and writes as a standard-tier `SecureString` through the parameter's write-only argument, so it is
  in neither the plan nor the state. Raise its `version` to write a new value.
- A credential a vendor issues is written by the calling root, under `prefix` and with `key_arn`, and stays only in its
  encrypted state.
- While `deletion_protection` is `true`, the key's guard makes `tofu destroy` fail.

## Usage

```hcl
module "cell_secrets" {
  source = "git::https://github.com/NCodeGroup/identity-platform.git//modules/aws-ssm-secrets?ref=<version>"

  name                  = "example-lab-cell-1-secrets"
  prefix                = "/example-platform/lab/cells/cell-1"
  reader_principal_arns = [module.external_secrets_identity.role_arn]

  generated_secrets = {
    "valkey/password" = {}
  }
}
```

A cell's `SecretStore` names the reader role, which the operator assumes from its own session:

```yaml
apiVersion: external-secrets.io/v1
kind: SecretStore
metadata:
  name: cell-1
  namespace: cell-1
spec:
  provider:
    aws:
      service: ParameterStore
      region: us-west-2
      role: arn:aws:iam::123456789012:role/example-lab-cell-1-secrets
```

<!-- BEGIN_TF_DOCS -->
<!-- prettier-ignore-start -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.13.0 |
| aws | >= 6.0, < 7.0 |
| random | >= 3.7, < 4.0 |

## Providers

| Name | Version |
| ---- | ------- |
| aws | >= 6.0, < 7.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| key | ../aws-kms-key | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_iam_role.reader](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.reader](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_ssm_parameter.generated](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssm_parameter) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_iam_policy_document.read](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.trust](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name of the reader role and the key's alias (for example `example-lab-cell-1-secrets`). | `string` | n/a | yes |
| prefix | Parameter Store path that holds the secrets, without a trailing slash (for example `/example-platform/lab/cells/cell-1`). | `string` | n/a | yes |
| reader\_principal\_arns | IAM roles that may assume the reader role, such as the role of the cluster's External Secrets Operator. | `list(string)` | n/a | yes |
| deletion\_protection | Protect the key from deletion: blocks `tofu destroy` of this component. Set false only for disposable environments. | `bool` | `true` | no |
| deletion\_window\_in\_days | Waiting period before a scheduled deletion of the key takes effect (7-30 days). | `number` | `30` | no |
| generated\_secrets | Secrets OpenTofu generates, keyed by their name under `prefix`. Each value is written through a write-only argument, so it is in neither the plan nor the state; raise `version` to write a new value. | ```map(object({ length = optional(number, 32) special = optional(bool, false) version = optional(number, 1) }))``` | `{}` | no |
| tags | Tags applied to every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| generated\_parameter\_names | Names of the parameters OpenTofu generated, keyed as `generated_secrets` is. |
| key\_arn | ARN of the key that encrypts the parameters. |
| prefix | Parameter Store path that holds the secrets. |
| reader\_role\_arn | ARN of the role a SecretStore assumes to read the parameters. |
<!-- prettier-ignore-end -->
<!-- END_TF_DOCS -->
