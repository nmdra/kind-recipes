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

# 2. Override recipe inputs in a private terraform.tfvars file or with TF_VAR_*.
variable "cluster_name" {
  type        = string
  description = "Cluster name. Keep it unique per state and Docker host."
  default     = "example-host-mounts"
  nullable    = false
}

variable "kubeconfig_path" {
  type        = string
  description = "Dedicated kubeconfig path. Null derives ~/.kube/kind-<cluster_name>."
  default     = null
}

variable "host_config_path" {
  type        = string
  description = "Host directory mounted read-only into every node. Null uses this recipe's config directory."
  default     = null
}

locals {
  kubeconfig_path  = pathexpand(var.kubeconfig_path != null ? var.kubeconfig_path : "~/.kube/kind-${var.cluster_name}")
  host_config_path = var.host_config_path != null ? abspath(pathexpand(var.host_config_path)) : abspath("${path.module}/config")
}

# 3. Mount the sample host directory into every node as read-only.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=v0.2.0"

  kind_cluster_name        = var.cluster_name
  kind_cluster_config_path = local.kubeconfig_path

  # The config directory must exist on the local Docker host.
  extra_mounts = [{
    host_path      = local.host_config_path
    container_path = "/etc/example-config"
    read_only      = true
  }]
}

# 4. Use outputs to select the cluster explicitly in kubectl commands.
output "cluster_name" {
  value = module.cluster.cluster_name
}

output "cluster_context" {
  value = module.cluster.cluster_context
}

output "kubeconfig_path" {
  value = module.cluster.kubeconfig_path
}
