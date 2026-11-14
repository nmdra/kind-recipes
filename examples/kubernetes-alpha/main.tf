module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-kubernetes-alpha"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-kubernetes-alpha")

  kind_cluster_node_image = var.kind_cluster_node_image
  worker_node_count       = 0
  feature_gates           = var.feature_gates
  runtime_config          = var.runtime_config
}
