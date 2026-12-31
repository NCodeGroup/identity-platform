resource "cloudflare_zone" "this" {
  account = {
    id = var.account_id
  }
  name = var.name
  type = "full"
}

# prevent_destroy can't take a variable, so a conditional guard blocks `tofu destroy` of the component while protected.
resource "terraform_data" "deletion_guard" {
  count = var.deletion_protection ? 1 : 0

  input = cloudflare_zone.this.id

  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_zone_dnssec" "this" {
  count = var.dnssec_enabled ? 1 : 0

  zone_id = cloudflare_zone.this.id
  status  = "active"
}

locals {
  # The certificate authorities Universal SSL uses, which Cloudflare otherwise adds as hidden CAA records
  # (https://developers.cloudflare.com/ssl/edge-certificates/caa-records/).
  universal_ssl_issuers = ["letsencrypt.org", "pki.goog", "ssl.com", "sectigo.com"]
  universal_ssl         = var.redirect_url != null
  issuers               = distinct(concat(var.caa_issuers, local.universal_ssl ? local.universal_ssl_issuers : []))

  caa_records = concat(
    [for ca in local.issuers : { tag = "issue", value = ca }],
    [for ca in local.issuers : { tag = "issuewild", value = ca }],
    var.caa_iodef == null ? [] : [{ tag = "iodef", value = var.caa_iodef }],
  )

  dmarc_value = var.dmarc_policy == null ? null : join("; ", compact([
    "v=DMARC1",
    "p=${var.dmarc_policy}",
    "sp=${var.dmarc_policy}",
    "adkim=s",
    "aspf=s",
    var.dmarc_report_email == null ? "" : "rua=mailto:${var.dmarc_report_email}",
  ]))
}

# Universal SSL publishes hidden CAA records for Cloudflare's own CAs, which would make the CAA records below incomplete,
# so only a redirecting zone, whose CAA records list those CAs, turns it on for its edge certificate.
resource "cloudflare_universal_ssl_setting" "this" {
  zone_id = cloudflare_zone.this.id
  enabled = local.universal_ssl
}

resource "cloudflare_dns_record" "caa" {
  for_each = { for r in local.caa_records : "${r.tag}:${r.value}" => r }

  zone_id = cloudflare_zone.this.id
  name    = var.name
  type    = "CAA"
  ttl     = 3600
  comment = var.record_comment

  data = {
    flags = 0
    tag   = each.value.tag
    value = each.value.value
  }
}

resource "cloudflare_dns_record" "dmarc" {
  count = local.dmarc_value == null ? 0 : 1

  zone_id = cloudflare_zone.this.id
  name    = "_dmarc.${var.name}"
  type    = "TXT"
  ttl     = 3600
  content = "\"${local.dmarc_value}\""
  comment = var.record_comment
}

resource "cloudflare_dns_record" "null_mx" {
  count = var.receives_mail ? 0 : 1

  zone_id  = cloudflare_zone.this.id
  name     = var.name
  type     = "MX"
  ttl      = 3600
  content  = "."
  priority = 0
  comment  = var.record_comment
}

resource "cloudflare_dns_record" "spf" {
  count = var.receives_mail ? 0 : 1

  zone_id = cloudflare_zone.this.id
  name    = var.name
  type    = "TXT"
  ttl     = 3600
  content = "\"v=spf1 -all\""
  comment = var.record_comment
}

# A redirect needs proxied records for Cloudflare to answer on; the address is a documentation one no request reaches.
resource "cloudflare_dns_record" "redirect" {
  for_each = local.universal_ssl ? toset([var.name, "www.${var.name}"]) : toset([])

  zone_id = cloudflare_zone.this.id
  name    = each.key
  type    = "A"
  ttl     = 1
  content = "192.0.2.1"
  proxied = true
  comment = var.record_comment
}

resource "cloudflare_ruleset" "redirect" {
  count = local.universal_ssl ? 1 : 0

  zone_id = cloudflare_zone.this.id
  name    = "redirect"
  kind    = "zone"
  phase   = "http_request_dynamic_redirect"

  rules = [{
    description = "Redirect the apex and www to ${var.redirect_url}"
    expression  = "(http.host in {\"${var.name}\" \"www.${var.name}\"})"
    action      = "redirect"
    enabled     = true

    action_parameters = {
      from_value = {
        status_code           = 301
        preserve_query_string = true

        target_url = {
          expression = "concat(\"${var.redirect_url}\", http.request.uri.path)"
        }
      }
    }
  }]
}
