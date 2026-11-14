module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-ha-cluster"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-ha-cluster")

  control_plane_node_count = 3
  worker_node_count        = 2
}
