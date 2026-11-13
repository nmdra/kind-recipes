resource "random_pet" "cluster" {
  length    = 2
  separator = "-"
}

locals {
  cluster_name = var.kind_cluster_name != "" ? var.kind_cluster_name : random_pet.cluster.id
}

resource "kind_cluster" "default" {
  name            = local.cluster_name
  node_image      = var.kind_cluster_node_image
  kubeconfig_path = pathexpand(var.kind_cluster_config_path)
  wait_for_ready  = true

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    runtime_config = var.runtime_config
    feature_gates  = var.feature_gates

    dynamic "node" {
      for_each = range(var.control_plane_node_count)
      content {
        role                   = "control-plane"
        kubeadm_config_patches = var.kubeadm_config_patches

        dynamic "extra_port_mappings" {
          for_each = node.value == 0 ? var.ingress_port_mappings : []
          content {
            container_port = extra_port_mappings.value.container_port
            host_port      = extra_port_mappings.value.host_port
            protocol       = upper(extra_port_mappings.value.protocol)
          }
        }

        dynamic "extra_mounts" {
          for_each = var.extra_mounts
          content {
            host_path       = extra_mounts.value.host_path
            container_path  = extra_mounts.value.container_path
            read_only       = extra_mounts.value.read_only
            propagation     = extra_mounts.value.propagation
            selinux_relabel = extra_mounts.value.selinux_relabel
          }
        }
      }
    }

    dynamic "node" {
      for_each = range(var.worker_node_count)
      content {
        role                   = "worker"
        kubeadm_config_patches = var.kubeadm_config_patches

        dynamic "extra_mounts" {
          for_each = var.extra_mounts
          content {
            host_path       = extra_mounts.value.host_path
            container_path  = extra_mounts.value.container_path
            read_only       = extra_mounts.value.read_only
            propagation     = extra_mounts.value.propagation
            selinux_relabel = extra_mounts.value.selinux_relabel
          }
        }
      }
    }
  }
}

resource "kind_load" "local_images" {
  for_each = var.local_images

  image        = each.value
  cluster_name = kind_cluster.default.name

  lifecycle {
    replace_triggered_by = [kind_cluster.default]
  }
}
