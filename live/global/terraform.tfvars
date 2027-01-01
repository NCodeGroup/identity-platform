aws_account_id        = "476352607311"
aws_region            = "us-west-2"
name_prefix           = "ncodeid-platform"
domain                = "nidentity.io"
cloudflare_account_id = "5f50e2c12912c7bca3dcd9c493f66ce2"

# security@ for security.txt, platform@ as the owner of every resource, postmaster@ and abuse@ (RFC 2142 / RFC 5321),
# and one per vendor account.
email_aliases = [
  "abuse",
  "docker-ncodegroup",
  "gitlab",
  "npm",
  "platform",
  "postmaster",
  "security",
]
