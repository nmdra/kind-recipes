module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-basic"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-basic")
}
