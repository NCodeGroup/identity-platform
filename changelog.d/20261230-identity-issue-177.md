### Added

- `aws-kms-roles-anywhere`: IAM Roles Anywhere access to one KMS key for a workload outside AWS: a trust anchor for the
  workload CA, a profile, and a role that can only encrypt and decrypt with the key and the `ncode-identity:root-context`
  encryption-context key; outputs the ARNs the `ncode-identity-host` chart takes
  ([NCodeGroup/identity#177](https://github.com/NCodeGroup/identity/issues/177)).
