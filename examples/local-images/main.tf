module "cluster" {
  source = "../../modules/kind-cluster"

  kind_cluster_name        = "example-local-images"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-local-images")
  local_images             = var.local_images
}
