module "cluster" {
  source = "../../modules/kind-cluster"

  kind_cluster_name        = "example-basic"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-basic")
}
