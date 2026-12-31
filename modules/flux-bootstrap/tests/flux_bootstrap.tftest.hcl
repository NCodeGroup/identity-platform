mock_provider "helm" {}

mock_provider "kubernetes" {}

variables {
  sync = {
    url  = "https://github.com/ExampleOrg/example-infra"
    ref  = "refs/tags/v1.2.3"
    path = "kubernetes/clusters/example"
  }
  cluster_settings = {
    acme_email = "ops@example.com"
  }
}

run "installs_the_operator_from_its_oci_registry" {
  command = plan

  assert {
    condition     = helm_release.operator.repository == "oci://ghcr.io/controlplaneio-fluxcd/charts" && helm_release.operator.chart == "flux-operator" && helm_release.operator.version == "0.65.0"
    error_message = "The operator must come from its OCI chart registry at the pinned version."
  }

  assert {
    condition     = helm_release.instance.chart == "flux-instance" && helm_release.instance.version == helm_release.operator.version
    error_message = "The instance chart must match the operator's version."
  }
}

run "instance_syncs_the_given_tag_and_path" {
  command = plan

  assert {
    condition     = yamldecode(helm_release.instance.values[0]).instance.sync.ref == "refs/tags/v1.2.3" && yamldecode(helm_release.instance.values[0]).instance.sync.path == "kubernetes/clusters/example"
    error_message = "The FluxInstance must sync the given tag and path."
  }

  assert {
    condition     = yamldecode(helm_release.instance.values[0]).instance.distribution.artifact == "oci://ghcr.io/controlplaneio-fluxcd/flux-operator-manifests:v0.65.0"
    error_message = "The distribution's manifests must be pinned to the operator's version."
  }

  assert {
    condition     = yamldecode(helm_release.instance.values[0]).instance.cluster.networkPolicy
    error_message = "Flux's controllers must run behind their network policy."
  }
}

run "cluster_settings_are_written" {
  command = plan

  assert {
    condition     = kubernetes_config_map_v1.cluster_settings.data["acme_email"] == "ops@example.com" && kubernetes_config_map_v1.cluster_settings.metadata[0].namespace == "flux-system"
    error_message = "cluster_settings must be written to flux-system/cluster-settings."
  }
}

run "rejects_plain_http_url" {
  command = plan

  variables {
    sync = {
      url  = "http://github.com/ExampleOrg/example-infra"
      ref  = "refs/tags/v1.2.3"
      path = "kubernetes/clusters/example"
    }
  }

  expect_failures = [var.sync]
}

run "rejects_a_branch_ref" {
  command = plan

  variables {
    sync = {
      url  = "https://github.com/ExampleOrg/example-infra"
      ref  = "refs/heads/main"
      path = "kubernetes/clusters/example"
    }
  }

  expect_failures = [var.sync]
}

run "rejects_a_path_that_climbs" {
  command = plan

  variables {
    sync = {
      url  = "https://github.com/ExampleOrg/example-infra"
      ref  = "refs/tags/v1.2.3"
      path = "../other"
    }
  }

  expect_failures = [var.sync]
}

run "rejects_invalid_setting_name" {
  command = plan

  variables {
    cluster_settings = {
      "acme-email" = "x"
    }
  }

  expect_failures = [var.cluster_settings]
}

run "rejects_bad_flux_version" {
  command = plan

  variables {
    flux_version = "latest"
  }

  expect_failures = [var.flux_version]
}

run "rejects_bad_operator_version" {
  command = plan

  variables {
    operator_version = "v0.65.0"
  }

  expect_failures = [var.operator_version]
}

run "rejects_an_absolute_path" {
  command = plan

  variables {
    sync = {
      url  = "https://github.com/ExampleOrg/example-infra"
      ref  = "refs/tags/v1.2.3"
      path = "/kubernetes/clusters/example"
    }
  }

  expect_failures = [var.sync]
}

run "rejects_an_interval_in_words" {
  command = plan

  variables {
    sync = {
      url      = "https://github.com/ExampleOrg/example-infra"
      ref      = "refs/tags/v1.2.3"
      path     = "kubernetes/clusters/example"
      interval = "5 minutes"
    }
  }

  expect_failures = [var.sync]
}

run "pulls_images_from_their_publishers_without_a_mirror" {
  command = plan

  assert {
    condition     = yamldecode(helm_release.instance.values[0]).instance.distribution.registry == "ghcr.io/fluxcd" && yamldecode(helm_release.operator.values[0]).image.repository == "ghcr.io/controlplaneio-fluxcd/flux-operator"
    error_message = "Without a mirror, Flux and the operator must come from their publishers' registries."
  }

  assert {
    condition     = yamldecode(helm_release.instance.values[0]).instance.distribution.variant == "upstream-alpine"
    error_message = "Without a mirror, Flux must be the upstream-alpine variant, which the operator picks for ghcr.io/fluxcd."
  }
}

run "pulls_every_image_from_the_mirror" {
  command = plan

  variables {
    image_mirror = "ghcr.io/example/mirror"
  }

  assert {
    condition     = yamldecode(helm_release.instance.values[0]).instance.distribution.registry == "ghcr.io/example/mirror/ghcr.io/fluxcd" && yamldecode(helm_release.instance.values[0]).instance.distribution.variant == "upstream-alpine"
    error_message = "Flux's images must come from the mirror's copy of ghcr.io/fluxcd, as the upstream-alpine variant."
  }

  assert {
    condition     = yamldecode(helm_release.operator.values[0]).image.repository == "ghcr.io/example/mirror/ghcr.io/controlplaneio-fluxcd/flux-operator"
    error_message = "The operator's image must come from the mirror."
  }
}

run "rejects_a_mirror_with_a_trailing_slash" {
  command = plan

  variables {
    image_mirror = "ghcr.io/example/mirror/"
  }

  expect_failures = [var.image_mirror]
}
