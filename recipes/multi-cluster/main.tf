# 1. Declare the Terraform and provider versions for this recipe.
terraform {
  required_version = "~> 1.15.0"
  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.13.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9.1"
    }
  }
}

# The Kind provider creates cluster nodes in local Docker.
provider "kind" {}
# Random provides a generated name when no cluster name is supplied.
provider "random" {}

# 2. Create two independent clusters with separate names and kubeconfig paths.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"
  # Each key creates a separate module instance.
  for_each = toset(["dev", "test"])

  kind_cluster_name        = "example-${each.key}"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-${each.key}")
  ingress_port_mappings    = []
}

# 3. Use outputs to select the cluster explicitly in kubectl commands.
output "clusters" {
  description = "Cluster names, canonical contexts, and dedicated kubeconfig paths. No credentials are exposed."
  value = { for key, cluster in module.cluster : key => {
    name            = cluster.cluster_name
    context         = cluster.cluster_context
    kubeconfig_path = cluster.kubeconfig_path
  } }
}
