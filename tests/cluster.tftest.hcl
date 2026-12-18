# Plan-only tests for the reusable cluster module. Mock providers prevent infrastructure changes.
mock_provider "kind" {
  mock_resource "kind_cluster" {
    defaults = {
      context_name = "kind-cluster-test"
    }
  }
}
mock_provider "random" {}

variables {
  kind_cluster_name        = "cluster-test"
  kind_cluster_config_path = "/tmp/kind-cluster-test"
}

run "defaults_and_outputs" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }

  assert {
    condition     = kind_cluster.default.name == "cluster-test"
    error_message = "Use the explicit cluster name without a suffix."
  }
  assert {
    condition     = kind_cluster.default.node_image == "kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5"
    error_message = "Keep the approved default node image."
  }
  assert {
    condition     = length(kind_cluster.default.kind_config[0].node) == 2
    error_message = "Create one control-plane node and one worker by default."
  }
  assert {
    condition     = length(kind_load.local_images) == 0
    error_message = "Local image loading must be opt-in."
  }
  assert {
    condition     = output.cluster_name == "cluster-test" && output.cluster_context == "kind-cluster-test"
    error_message = "Expose cluster name and canonical context outputs."
  }
  assert {
    condition     = output.kubeconfig_path == "/tmp/kind-cluster-test"
    error_message = "Expose the dedicated kubeconfig path."
  }
}

run "zero_workers_and_direct_maps" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    worker_node_count = 0
    feature_gates     = { GenericWorkload = true }
    runtime_config    = { "scheduling.k8s.io/v1beta1" = "true" }
  }

  assert {
    condition     = length(kind_cluster.default.kind_config[0].node) == 1 && kind_cluster.default.kind_config[0].node[0].role == "control-plane"
    error_message = "Zero workers must create only the control plane."
  }
  assert {
    condition     = tostring(kind_cluster.default.kind_config[0].feature_gates["GenericWorkload"]) == "true" && kind_cluster.default.kind_config[0].runtime_config["scheduling.k8s.io/v1beta1"] == "true"
    error_message = "Apply feature gates and runtime configuration directly."
  }
  assert {
    condition     = alltrue([for node in kind_cluster.default.kind_config[0].node : length(node.extra_port_mappings) == 0])
    error_message = "Do not reserve host ports by default."
  }
}

run "local_image_loading" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    local_images = ["frontend:dev-1", "backend:dev-1"]
  }

  assert {
    condition = (
      length(kind_load.local_images) == 2 &&
      kind_load.local_images["frontend:dev-1"].image == "frontend:dev-1" &&
      kind_load.local_images["backend:dev-1"].image == "backend:dev-1" &&
      alltrue([for load in kind_load.local_images : load.cluster_name == "cluster-test"])
    )
    error_message = "Load each requested local image into the selected cluster."
  }
}

run "port_mapping_normalization" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    control_plane_node_count = 2
    ingress_port_mappings    = [{ container_port = 80, host_port = 18080, protocol = "tcp" }]
  }

  assert {
    condition     = kind_cluster.default.kind_config[0].node[0].extra_port_mappings[0].protocol == "TCP"
    error_message = "Normalize port protocols to uppercase."
  }
  assert {
    condition     = length(kind_cluster.default.kind_config[0].node[1].extra_port_mappings) == 0
    error_message = "Apply host port mappings only to the first control-plane node."
  }
}

run "custom_node_image" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "localhost:5000/team/node:dev@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }

  assert {
    condition     = kind_cluster.default.node_image == "localhost:5000/team/node:dev@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    error_message = "Preserve an approved custom node image reference."
  }
}

run "invalid_image" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "kindest/node"
  }
  expect_failures = [var.kind_cluster_node_image]
}

run "invalid_cluster_name" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_name = "Invalid Name"
  }
  expect_failures = [var.kind_cluster_name]
}

run "blank_kubeconfig" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_config_path = "   "
  }
  expect_failures = [var.kind_cluster_config_path]
}

run "fractional_worker_count" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    worker_node_count = 1.5
  }
  expect_failures = [var.worker_node_count]
}

run "duplicate_host_ports" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    ingress_port_mappings = [
      { container_port = 80, host_port = 18080, protocol = "TCP" },
      { container_port = 81, host_port = 18080, protocol = "tcp" },
    ]
  }
  expect_failures = [var.ingress_port_mappings]
}
