# These tests only plan with mocked providers. They never create a cluster.
mock_provider "kind" {
  override_during = plan
  mock_resource "kind_cluster" {
    defaults = {
      context_name = "kind-upgrade-test"
    }
  }
}
mock_provider "docker" {}
mock_provider "random" {}

variables {
  kind_cluster_name = "upgrade-test"
}

run "networking_disabled_by_default" {
  command = plan
  assert {
    condition     = length(module.cloud_provider) == 0
    error_message = "The controller must remain opt-in."
  }
}

run "canonical_context" {
  command = plan

  assert {
    condition     = output.cluster_context == "kind-upgrade-test"
    error_message = "Expose the provider-reported canonical context."
  }
}

run "fractional_workers" {
  command = plan
  variables {
    worker_node_count = 1.5
  }
  expect_failures = [var.worker_node_count]
}

run "fractional_control_planes" {
  command = plan
  variables {
    control_plane_node_count = 1.5
  }
  expect_failures = [var.control_plane_node_count]
}

run "blank_name" {
  command = plan
  variables {
    kind_cluster_name = "   "
  }
  expect_failures = [var.kind_cluster_name]
}

run "blank_kubeconfig" {
  command = plan
  variables {
    kind_cluster_config_path = "   "
  }
  expect_failures = [var.kind_cluster_config_path]
}

run "fractional_host_port" {
  command = plan
  variables {
    ingress_port_mappings = [{ container_port = 80, host_port = 18080.5, protocol = "TCP" }]
  }
  expect_failures = [var.ingress_port_mappings]
}

run "fractional_container_port" {
  command = plan
  variables {
    ingress_port_mappings = [{ container_port = 80.5, host_port = 18080, protocol = "TCP" }]
  }
  expect_failures = [var.ingress_port_mappings]
}

run "duplicate_host_ports" {
  command = plan
  variables {
    ingress_port_mappings = [{ container_port = 80, host_port = 18080, protocol = "TCP" }, { container_port = 81, host_port = 18080, protocol = "tcp" }]
  }
  expect_failures = [var.ingress_port_mappings]
}

run "duplicate_mappings" {
  command = plan
  variables {
    ingress_port_mappings = [{ container_port = 80, host_port = 18080, protocol = "TCP" }, { container_port = 80, host_port = 18080, protocol = "tcp" }]
  }
  expect_failures = [var.ingress_port_mappings]
}

run "stable_name_without_controller" {
  command = plan
  variables { enable_ingress_lb = false }
  assert {
    condition     = output.cluster_name == "upgrade-test" && length(module.cloud_provider) == 0
    error_message = "Controller opt-in must not change the cluster name."
  }
}

run "stable_name_with_controller" {
  command = plan
  variables { enable_ingress_lb = true }
  assert {
    condition     = output.cluster_name == "upgrade-test" && length(module.cloud_provider) == 1
    error_message = "Controller opt-in must not change the cluster name."
  }
}

run "dedicated_default_kubeconfig" {
  command = plan
  assert {
    condition     = output.kubeconfig_path == pathexpand("~/.kube/kind-terraform")
    error_message = "The root default must not use the shared user kubeconfig."
  }
}
