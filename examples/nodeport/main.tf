module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-nodeport"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-nodeport")

  ingress_port_mappings = [{
    container_port = 30080
    host_port      = 18080
    protocol       = "TCP"
  }]
}
