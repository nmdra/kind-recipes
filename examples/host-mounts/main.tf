module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-host-mounts"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-host-mounts")

  extra_mounts = [{
    host_path      = abspath("${path.module}/config")
    container_path = "/etc/example-config"
    read_only      = true
  }]
}
