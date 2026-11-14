module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-feature-gates"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-feature-gates")

  feature_gates = {
    GenericWorkload = true
  }
  runtime_config = {
    "scheduling.k8s.io/v1beta1" = "true"
  }
}
