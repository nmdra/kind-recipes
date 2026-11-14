module "cluster" {
  source   = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"
  for_each = toset(["dev", "test"])

  kind_cluster_name        = "example-${each.key}"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-${each.key}")
  ingress_port_mappings    = []
}
