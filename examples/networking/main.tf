module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-networking"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-networking")
  ingress_port_mappings = [
    { container_port = 80, host_port = 30082, protocol = "tcp" },
    { container_port = 443, host_port = 30443, protocol = "tcp" }
  ]
}

# One controller serves all Kind clusters on this local Docker daemon.
# Module-level depends_on works because neither child configures a provider.
module "cloud_provider" {
  source     = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/cloud-provider-kind?ref=main"
  depends_on = [module.cluster]
}
