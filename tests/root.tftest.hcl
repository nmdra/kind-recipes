# Plan-only tests for the root wrapper. Mock providers prevent infrastructure changes.
mock_provider "kind" {
  mock_resource "kind_cluster" {
    defaults = {
      context_name = "kind-root-test"
    }
  }
}
mock_provider "random" {}
mock_provider "docker" {}

variables {
  kind_cluster_name        = "root-test"
  kind_cluster_config_path = "/tmp/kind-root-test"
}

run "controller_disabled_by_default" {
  command = plan

  assert {
    condition     = length(module.cloud_provider) == 0
    error_message = "Keep the shared controller opt-in."
  }
  assert {
    condition     = output.cluster_name == "root-test" && output.cluster_context == "kind-root-test"
    error_message = "Expose the cluster name and canonical context."
  }
  assert {
    condition     = output.kubeconfig_path == "/tmp/kind-root-test"
    error_message = "Expose the dedicated root kubeconfig path."
  }
}

run "controller_enabled_keeps_cluster_name" {
  command = plan
  variables {
    enable_ingress_lb = true
  }

  assert {
    condition     = output.cluster_name == "root-test" && length(module.cloud_provider) == 1
    error_message = "Enabling the controller must not change the cluster name."
  }
  assert {
    condition     = module.cloud_provider[0].container_name == "cloud-provider-kind"
    error_message = "Expose the managed controller container name when enabled."
  }
}

run "custom_docker_host_keeps_controller_opt_in" {
  command = plan
  variables {
    enable_ingress_lb = true
    docker_host       = "unix:///run/user/1000/docker.sock"
  }

  assert {
    condition     = length(module.cloud_provider) == 1 && module.cloud_provider[0].container_name == "cloud-provider-kind"
    error_message = "A local custom Docker host must still enable the controller."
  }
}

run "remote_docker_allowed_when_controller_disabled" {
  command = plan
  variables {
    enable_ingress_lb = false
    docker_host       = "tcp://docker.example:2375"
  }

  assert {
    condition     = length(module.cloud_provider) == 0
    error_message = "Keep remote provider configuration behavior unchanged while the controller is disabled."
  }
}

