# Runnable root wrapper. Reusable consumers should call modules/kind-cluster.
locals {
  # The controller mounts the same local socket used by the Docker provider.
  # The placeholder keeps validation harmless when the controller is disabled.
  cloud_provider_docker_socket_path = var.enable_ingress_lb ? trimprefix(var.docker_host, "unix://") : "/var/run/docker.sock"
}

module "cluster" {
  source = "./modules/kind-cluster"

  kind_cluster_name        = var.kind_cluster_name
  kind_cluster_node_image  = var.kind_cluster_node_image
  kind_cluster_config_path = var.kind_cluster_config_path
  control_plane_node_count = var.control_plane_node_count
  worker_node_count        = var.worker_node_count
  local_images             = var.local_images
  feature_gates            = var.feature_gates
  runtime_config           = var.runtime_config
  kubeadm_config_patches   = var.kubeadm_config_patches
  extra_mounts             = var.extra_mounts
  ingress_port_mappings    = var.ingress_port_mappings
}

# This root must be the only owner of this controller on the Docker daemon.
module "cloud_provider" {
  count      = var.enable_ingress_lb ? 1 : 0
  source     = "./modules/cloud-provider-kind"
  depends_on = [module.cluster]

  cloud_provider_kind_image           = var.cloud_provider_kind_image
  cloud_provider_kind_gateway_channel = var.cloud_provider_kind_gateway_channel
  docker_socket_path                  = local.cloud_provider_docker_socket_path
}
