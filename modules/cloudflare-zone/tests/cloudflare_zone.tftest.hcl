# The ruleset checks that its zone ID is a 32-character hexadecimal ID, which a generated mock value isn't.
mock_provider "cloudflare" {
  mock_resource "cloudflare_zone" {
    defaults = {
      id = "fedcba9876543210fedcba9876543210"
    }
  }
}

variables {
  account_id         = "0123456789abcdef0123456789abcdef"
  name               = "example.com"
  caa_iodef          = "mailto:security@example.com"
  dmarc_report_email = "dmarc@example.com"
  record_comment     = "managed_by=opentofu source=exampleorg/example-infra/live/bootstrap"
}

run "zone_is_signed_and_hardened" {
  command = plan

  assert {
    condition     = cloudflare_zone.this.type == "full"
    error_message = "The zone must be a full (authoritative) setup."
  }

  assert {
    condition     = cloudflare_zone_dnssec.this[0].status == "active"
    error_message = "DNSSEC must be enabled by default."
  }

  assert {
    condition = toset(keys(cloudflare_dns_record.caa)) == toset([
      "issue:letsencrypt.org",
      "issuewild:letsencrypt.org",
      "iodef:mailto:security@example.com",
    ])
    error_message = "CAA must allow only the configured CAs, including for wildcards."
  }

  assert {
    condition     = cloudflare_universal_ssl_setting.this.enabled == false
    error_message = "Universal SSL must be off, or Cloudflare publishes CAA records for its own CAs beside the configured ones."
  }

  assert {
    condition     = cloudflare_dns_record.dmarc[0].content == "\"v=DMARC1; p=reject; sp=reject; adkim=s; aspf=s; rua=mailto:dmarc@example.com\""
    error_message = "DMARC must reject unauthenticated mail for the apex and subdomains."
  }

  assert {
    condition     = length(terraform_data.deletion_guard) == 1
    error_message = "The zone must be protected from deletion by default."
  }
}

run "dmarc_and_dnssec_can_be_turned_off" {
  command = plan

  variables {
    dnssec_enabled      = false
    dmarc_policy        = null
    deletion_protection = false
  }

  assert {
    condition     = length(cloudflare_zone_dnssec.this) == 0 && length(cloudflare_dns_record.dmarc) == 0
    error_message = "DNSSEC and DMARC must be optional."
  }

  assert {
    condition     = length(terraform_data.deletion_guard) == 0
    error_message = "Disposable zones must be destroyable."
  }
}

run "a_zone_without_mail_refuses_it" {
  command = plan

  assert {
    condition     = cloudflare_dns_record.null_mx[0].content == "." && cloudflare_dns_record.null_mx[0].priority == 0 && cloudflare_dns_record.null_mx[0].type == "MX"
    error_message = "A zone that receives no mail must publish a null MX record."
  }

  assert {
    condition     = cloudflare_dns_record.spf[0].content == "\"v=spf1 -all\""
    error_message = "A zone that sends no mail must publish an SPF record that authorizes no sender."
  }
}

run "a_zone_that_receives_mail_leaves_mx_to_email_routing" {
  command = plan

  variables {
    receives_mail = true
  }

  assert {
    condition     = length(cloudflare_dns_record.null_mx) == 0 && length(cloudflare_dns_record.spf) == 0
    error_message = "A zone that receives mail must leave its MX and SPF records to Email Routing."
  }

  assert {
    condition     = length(cloudflare_dns_record.dmarc) == 1
    error_message = "DMARC must still be published for a zone that receives mail."
  }
}

run "a_zone_without_redirect_serves_nothing" {
  command = plan

  assert {
    condition     = length(cloudflare_dns_record.redirect) == 0 && length(cloudflare_ruleset.redirect) == 0
    error_message = "A zone with no redirect_url must publish no redirect."
  }
}

run "a_redirect_zone_redirects_apex_and_www" {
  command = plan

  variables {
    redirect_url = "https://example.org"
  }

  assert {
    condition     = toset(keys(cloudflare_dns_record.redirect)) == toset(["example.com", "www.example.com"]) && alltrue([for r in values(cloudflare_dns_record.redirect) : r.proxied])
    error_message = "The apex and www must be proxied so Cloudflare answers them with the redirect."
  }

  assert {
    condition     = cloudflare_ruleset.redirect[0].phase == "http_request_dynamic_redirect" && cloudflare_ruleset.redirect[0].rules[0].expression == "(http.host in {\"example.com\" \"www.example.com\"})"
    error_message = "The redirect rule must match only the apex and www."
  }

  assert {
    condition = (
      cloudflare_ruleset.redirect[0].rules[0].action_parameters.from_value.status_code == 301 &&
      cloudflare_ruleset.redirect[0].rules[0].action_parameters.from_value.preserve_query_string &&
      cloudflare_ruleset.redirect[0].rules[0].action_parameters.from_value.target_url.expression == "concat(\"https://example.org\", http.request.uri.path)"
    )
    error_message = "The redirect must be a 301 to redirect_url that keeps the path and query string."
  }

  assert {
    condition     = cloudflare_universal_ssl_setting.this.enabled
    error_message = "A redirect zone must turn Universal SSL on for its edge certificate."
  }

  assert {
    condition = toset(keys(cloudflare_dns_record.caa)) == toset([
      "issue:letsencrypt.org", "issuewild:letsencrypt.org",
      "issue:pki.goog", "issuewild:pki.goog",
      "issue:ssl.com", "issuewild:ssl.com",
      "issue:sectigo.com", "issuewild:sectigo.com",
      "iodef:mailto:security@example.com",
    ])
    error_message = "A redirect zone's CAA records must list every CA Universal SSL uses, so Cloudflare adds none of its own."
  }
}

run "rejects_a_redirect_with_a_path" {
  command = plan

  variables {
    redirect_url = "https://example.org/home"
  }

  expect_failures = [var.redirect_url]
}

run "rejects_empty_caa_issuers" {
  command = plan

  variables {
    caa_issuers = []
  }

  expect_failures = [var.caa_issuers]
}

run "rejects_bad_dmarc_policy" {
  command = plan

  variables {
    dmarc_policy = "block"
  }

  expect_failures = [var.dmarc_policy]
}
