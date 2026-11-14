module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-single-node"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-single-node")

  control_plane_node_count = 1
  worker_node_count        = 0
}
