module "cluster" {
  source   = "../../modules/kind-cluster"
  for_each = toset(["dev", "test"])

  kind_cluster_name        = "example-${each.key}"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-${each.key}")
  ingress_port_mappings    = []
}
