# 1. Declare the OpenTofu and provider versions for this recipe.
terraform {
  required_version = "~> 1.13.12"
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

# 2. Set recipe inputs here or in a private terraform.tfvars file.
variable "clusters" {
  description = "Map of module instance key to cluster name and optional dedicated kubeconfig path. Null kubeconfig derives ~/.kube/kind-<name>."
  type = map(object({
    name            = string
    kubeconfig_path = optional(string)
  }))
  default = {
    dev  = { name = "example-dev" }
    test = { name = "example-test" }
  }
  nullable = false
}

locals {
  clusters = {
    for key, cluster in var.clusters : key => {
      name            = cluster.name
      kubeconfig_path = pathexpand(cluster.kubeconfig_path != null ? cluster.kubeconfig_path : "~/.kube/kind-${cluster.name}")
    }
  }
}

# 3. Create two independent clusters with separate names and kubeconfig paths.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=v0.2.0"
  # Each key creates a separate module instance.
  for_each = local.clusters

  kind_cluster_name        = each.value.name
  kind_cluster_config_path = each.value.kubeconfig_path
  ingress_port_mappings    = []
}

# 4. Use outputs to select the cluster explicitly in kubectl commands.
output "clusters" {
  description = "Cluster names, canonical contexts, and dedicated kubeconfig paths. No credentials are exposed."
  value = { for key, cluster in module.cluster : key => {
    name            = cluster.cluster_name
    context         = cluster.cluster_context
    kubeconfig_path = cluster.kubeconfig_path
  } }
}
