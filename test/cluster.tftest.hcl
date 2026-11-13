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
  kind_cluster_name        = "upgrade-test"
  kind_cluster_config_path = "~/.kube/kind-terraform"
}

run "published_kubernetes_default" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }

  assert {
    condition     = kind_cluster.default.node_image == "kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5"
    error_message = "Use the Kubernetes 1.37.0 image published for Kind 0.33.0."
  }
}

run "no_local_images_by_default" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  assert {
    condition     = length(kind_load.local_images) == 0
    error_message = "Image loading must be opt-in."
  }
}

run "two_local_images" {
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
      alltrue([for load in kind_load.local_images : load.cluster_name == "upgrade-test"])
    )
    error_message = "Load each requested local image into the selected cluster."
  }
}

run "custom_tag" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "kindest/node:custom"
  }
  assert {
    condition     = kind_cluster.default.node_image == "kindest/node:custom"
    error_message = "Preserve the supplied custom image reference."
  }
}

run "registry_port" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "localhost:5000/node:dev"
  }
  assert {
    condition     = kind_cluster.default.node_image == "localhost:5000/node:dev"
    error_message = "Preserve the supplied custom image reference."
  }
}

run "registry_host" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "registry.example.com/team/node:dev"
  }
  assert {
    condition     = kind_cluster.default.node_image == "registry.example.com/team/node:dev"
    error_message = "Preserve the supplied custom image reference."
  }
}

run "pinned_custom_image" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "localhost:5000/node:dev@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }
  assert {
    condition     = kind_cluster.default.node_image == "localhost:5000/node:dev@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    error_message = "Preserve the supplied custom image reference."
  }
}

run "empty_image" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = ""
  }
  expect_failures = [var.kind_cluster_node_image]
}

run "missing_tag" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "kindest/node"
  }
  expect_failures = [var.kind_cluster_node_image]
}

run "empty_tag" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "kindest/node:"
  }
  expect_failures = [var.kind_cluster_node_image]
}

run "image_whitespace" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "kindest/node:dev latest"
  }
  expect_failures = [var.kind_cluster_node_image]
}

run "short_digest" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "kindest/node:dev@sha256:abc"
  }
  expect_failures = [var.kind_cluster_node_image]
}

run "invalid_digest" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "kindest/node:dev@sha256:zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz"
  }
  expect_failures = [var.kind_cluster_node_image]
}

run "unsupported_digest" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    kind_cluster_node_image = "kindest/node:dev@sha512:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }
  expect_failures = [var.kind_cluster_node_image]
}

run "blank_local_image" {
  command = plan
  module {
    source = "./modules/kind-cluster"
  }
  variables {
    local_images = ["   "]
  }
  expect_failures = [var.local_images]
}
run "zero_workers_and_direct_maps" {
  command = plan
  module { source = "./modules/kind-cluster" }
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
    error_message = "Apply maps directly without enable flags."
  }
  assert {
    condition     = alltrue([for node in kind_cluster.default.kind_config[0].node : length(node.extra_port_mappings) == 0])
    error_message = "Clusters must not reserve static ports by default."
  }
  assert {
    condition     = output.kubeconfig_path == kind_cluster.default.kubeconfig_path && output.kubeconfig_path == pathexpand("~/.kube/kind-terraform")
    error_message = "Expose the resource-derived dedicated kubeconfig path."
  }
}

run "lowercase_protocol" {
  command = plan
  module { source = "./modules/kind-cluster" }
  variables {
    ingress_port_mappings = [{ container_port = 80, host_port = 18080, protocol = "tcp" }]
  }
  assert {
    condition     = kind_cluster.default.kind_config[0].node[0].extra_port_mappings[0].protocol == "TCP"
    error_message = "Normalize lower-case protocols before provider input."
  }
}

run "fractional_workers" {
  command = plan
  module { source = "./modules/kind-cluster" }
  variables {
    worker_node_count = 1.5
  }
  expect_failures = [var.worker_node_count]
}

run "fractional_control_planes" {
  command = plan
  module { source = "./modules/kind-cluster" }
  variables {
    control_plane_node_count = 1.5
  }
  expect_failures = [var.control_plane_node_count]
}

run "blank_name" {
  command = plan
  module { source = "./modules/kind-cluster" }
  variables {
    kind_cluster_name = "   "
  }
  expect_failures = [var.kind_cluster_name]
}

run "blank_kubeconfig" {
  command = plan
  module { source = "./modules/kind-cluster" }
  variables {
    kind_cluster_config_path = "   "
  }
  expect_failures = [var.kind_cluster_config_path]
}

run "fractional_host_port" {
  command = plan
  module { source = "./modules/kind-cluster" }
  variables {
    ingress_port_mappings = [{ container_port = 80, host_port = 18080.5, protocol = "TCP" }]
  }
  expect_failures = [var.ingress_port_mappings]
}

run "fractional_container_port" {
  command = plan
  module { source = "./modules/kind-cluster" }
  variables {
    ingress_port_mappings = [{ container_port = 80.5, host_port = 18080, protocol = "TCP" }]
  }
  expect_failures = [var.ingress_port_mappings]
}

run "duplicate_host_ports" {
  command = plan
  module { source = "./modules/kind-cluster" }
  variables {
    ingress_port_mappings = [{ container_port = 80, host_port = 18080, protocol = "TCP" }, { container_port = 81, host_port = 18080, protocol = "tcp" }]
  }
  expect_failures = [var.ingress_port_mappings]
}

run "duplicate_mappings" {
  command = plan
  module { source = "./modules/kind-cluster" }
  variables {
    ingress_port_mappings = [{ container_port = 80, host_port = 18080, protocol = "TCP" }, { container_port = 80, host_port = 18080, protocol = "tcp" }]
  }
  expect_failures = [var.ingress_port_mappings]
}
