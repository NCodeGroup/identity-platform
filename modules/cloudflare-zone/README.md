# cloudflare-zone

A Cloudflare DNS zone with the records every zone should have from day one
([ADR-1495](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1495-the-hosted-platform-runs-customer-environments-as-tenants-on-production-under-the-ncodeid-net-platform-domain.md)).

- **DNSSEC** on by default. After the zone is active, publish the DS record from the `dnssec` output at the registrar.
- **CAA** records allow only the listed certificate authorities (Let's Encrypt by default) for both `issue` and
  `issuewild`, with an optional `iodef` address for violation reports.
- **Universal SSL** is off unless the zone redirects. While it is on, Cloudflare publishes hidden CAA records for its
  own CAs beside the listed ones, so the CAA records would no longer be the only CAs that can issue for the zone. A
  DNS-only host gets its certificate elsewhere and never uses it. A host proxied through Cloudflare needs its own edge
  certificate: an advanced certificate from a CA in `caa_issuers`, or an uploaded one.
- **Redirects:** with `redirect_url`, the apex and `www.` answer every request with a 301 to that origin, keeping the
  path and query string, through proxied records and a single redirect rule. Such a zone turns Universal SSL on for
  its edge certificate and lists Cloudflare's CAs (Let's Encrypt, Google Trust Services, SSL.com and Sectigo) in its
  CAA records, so the records still name every CA that can issue for it. The Cloudflare token that applies it needs
  *Zone → Single Redirect → Edit*.
- **DMARC** at `p=reject` with strict alignment, so nobody can send mail as the domain. Add a report address with
  `dmarc_report_email`.
- **No mail unless it receives mail:** a zone whose `receives_mail` is `false`, the default, publishes a null MX record
  and an SPF record that authorizes no sender, so no mail is accepted for or sent from the domain. Set it `true` for a
  domain whose Email Routing manages its MX and SPF records.
- Records carry `record_comment` — pass the `comment` output of the [`tags`](../tags) module, since Cloudflare's Free
  plan has no record tags.
- While `deletion_protection` is `true`, a guard resource makes `tofu destroy` fail; deleting a zone takes the domain
  off the internet.

The zone is created as a full (authoritative) zone. Until the registrar points the domain at the zone's `name_servers`,
its status stays `pending`.

## Usage

```hcl
module "zone" {
  source = "git::https://github.com/NCodeGroup/identity-platform.git//modules/cloudflare-zone?ref=<version>"

  account_id     = "0123456789abcdef0123456789abcdef"
  name           = "example.com"
  caa_iodef      = "mailto:security@example.com"
  record_comment = module.tags.comment
}

output "registrar" {
  value = {
    name_servers = module.zone.name_servers
    ds           = module.zone.dnssec
  }
}
```

<!-- BEGIN_TF_DOCS -->
<!-- prettier-ignore-start -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.13.0 |
| cloudflare | >= 5.13, < 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| cloudflare | >= 5.13, < 6.0 |
| terraform | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [cloudflare_dns_record.caa](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/dns_record) | resource |
| [cloudflare_dns_record.dmarc](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/dns_record) | resource |
| [cloudflare_dns_record.null_mx](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/dns_record) | resource |
| [cloudflare_dns_record.redirect](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/dns_record) | resource |
| [cloudflare_dns_record.spf](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/dns_record) | resource |
| [cloudflare_ruleset.redirect](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/ruleset) | resource |
| [cloudflare_universal_ssl_setting.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/universal_ssl_setting) | resource |
| [cloudflare_zone.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/zone) | resource |
| [cloudflare_zone_dnssec.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/zone_dnssec) | resource |
| [terraform_data.deletion_guard](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/resources/data) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| account\_id | Cloudflare account ID that owns the zone. | `string` | n/a | yes |
| name | Apex domain of the zone, for example `example.com`. | `string` | n/a | yes |
| caa\_iodef | Optional `mailto:` or `https:` URL where CAs report issuance violations. | `string` | `null` | no |
| caa\_issuers | Certificate authorities allowed to issue certificates (and wildcards) for the zone. | `list(string)` | ```[ "letsencrypt.org" ]``` | no |
| deletion\_protection | Protect the zone from deletion: blocks `tofu destroy` of this component. Set false only for disposable zones. | `bool` | `true` | no |
| dmarc\_policy | DMARC policy for the apex (`none`, `quarantine`, or `reject`), or null to leave DMARC unmanaged. | `string` | `"reject"` | no |
| dmarc\_report\_email | Optional address that receives aggregate DMARC reports. | `string` | `null` | no |
| dnssec\_enabled | Sign the zone with DNSSEC. The DS record from the `dnssec` output must then be added at the registrar. | `bool` | `true` | no |
| receives\_mail | Whether the domain receives mail, such as through Email Routing, which then manages its MX and SPF records. When false, the zone publishes a null MX record and an SPF record that authorizes no sender, so no mail is accepted for or sent from the domain. | `bool` | `false` | no |
| record\_comment | Stable provenance comment for managed records (at most 100 characters on the Free plan). | `string` | `null` | no |
| redirect\_url | Origin, such as `https://example.com`, that the apex and `www.` redirect to with a 301, keeping the path and query string; null serves nothing. A redirecting zone turns Universal SSL on for its edge certificate and lists Cloudflare's certificate authorities in its CAA records. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| dnssec | DS record fields to add at the registrar, or null when DNSSEC is disabled. |
| name\_servers | Nameservers to set at the registrar. |
| status | Zone status; `pending` until the registrar delegates to the name\_servers. |
| zone\_id | Cloudflare zone ID. |
<!-- prettier-ignore-end -->
<!-- END_TF_DOCS -->
