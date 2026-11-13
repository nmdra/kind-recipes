# Plan-only controller contract tests.
mock_provider "docker" {}

run "standard_controller" {
  command = plan
  module {
    source = "./modules/cloud-provider-kind"
  }
  variables {
  }
  assert {
    condition     = docker_image.cloud_provider.name == "registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0"
    error_message = "Use the approved controller release."
  }
  assert {
    condition     = docker_container.cloud_provider.command == tolist(["--gateway-channel=standard"])
    error_message = "Use the standard channel without connectivity override flags."
  }
}

run "experimental_gateway_channel" {
  command = plan
  module {
    source = "./modules/cloud-provider-kind"
  }
  variables {
    cloud_provider_kind_gateway_channel = "experimental"
  }
  assert {
    condition     = docker_container.cloud_provider.command == tolist(["--gateway-channel=experimental"])
    error_message = "Forward the selected Gateway channel."
  }
}

run "disabled_gateway_channel" {
  command = plan
  module {
    source = "./modules/cloud-provider-kind"
  }
  variables {
    cloud_provider_kind_gateway_channel = "disabled"
  }
  assert {
    condition     = docker_container.cloud_provider.command == tolist(["--gateway-channel=disabled"])
    error_message = "Forward the selected Gateway channel."
  }
}

run "blank_controller_image" {
  command = plan
  module {
    source = "./modules/cloud-provider-kind"
  }
  variables {
    cloud_provider_kind_image = "  "
  }
  expect_failures = [var.cloud_provider_kind_image]
}
run "invalid_gateway_channel" {
  command = plan
  module {
    source = "./modules/cloud-provider-kind"
  }
  variables {
    cloud_provider_kind_gateway_channel = "latest"
  }
  expect_failures = [var.cloud_provider_kind_gateway_channel]
}
