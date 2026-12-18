# Plan-only tests for the shared cloud-provider-kind module.
mock_provider "docker" {}

run "default_controller" {
  command = plan
  module {
    source = "./modules/cloud-provider-kind"
  }

  assert {
    condition     = docker_image.cloud_provider.name == "registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0"
    error_message = "Keep the approved controller image."
  }
  assert {
    condition     = docker_container.cloud_provider.name == "cloud-provider-kind"
    error_message = "Keep the default controller container name."
  }
  assert {
    condition     = docker_container.cloud_provider.command == tolist(["--gateway-channel=standard"])
    error_message = "Use the standard channel without connectivity override flags."
  }
  assert {
    condition     = one([for volume in docker_container.cloud_provider.volumes : volume.host_path if volume.container_path == "/var/run/docker.sock"]) == "/var/run/docker.sock"
    error_message = "Mount the configured local Docker socket into the controller."
  }
  assert {
    condition     = output.container_name == "cloud-provider-kind"
    error_message = "Expose the managed container name."
  }
}

run "custom_controller_inputs" {
  command = plan
  module {
    source = "./modules/cloud-provider-kind"
  }
  variables {
    container_name                      = "custom-controller"
    cloud_provider_kind_image           = "example.invalid/controller:test"
    cloud_provider_kind_gateway_channel = "experimental"
    docker_socket_path                  = "/run/user/1000/docker.sock"
  }

  assert {
    condition     = docker_container.cloud_provider.name == "custom-controller" && output.container_name == "custom-controller"
    error_message = "Forward the configured container name."
  }
  assert {
    condition     = docker_image.cloud_provider.name == "example.invalid/controller:test"
    error_message = "Forward the configured controller image."
  }
  assert {
    condition     = docker_container.cloud_provider.command == tolist(["--gateway-channel=experimental"])
    error_message = "Forward the configured Gateway channel."
  }
  assert {
    condition     = one([for volume in docker_container.cloud_provider.volumes : volume.host_path if volume.container_path == "/var/run/docker.sock"]) == "/run/user/1000/docker.sock"
    error_message = "Mount the configured Docker socket path."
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
    error_message = "Forward the disabled Gateway channel."
  }
}

run "blank_container_name" {
  command = plan
  module {
    source = "./modules/cloud-provider-kind"
  }
  variables {
    container_name = "   "
  }
  expect_failures = [var.container_name]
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

run "remote_docker_socket_rejected" {
  command = plan
  module {
    source = "./modules/cloud-provider-kind"
  }
  variables {
    docker_socket_path = "tcp://docker.example:2375"
  }
  expect_failures = [var.docker_socket_path]
}
