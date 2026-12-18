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
variable "cluster_name" {
  type        = string
  description = "Cluster name. Keep it unique per state and Docker host."
  default     = "example-local-images"
  nullable    = false
}

variable "kubeconfig_path" {
  type        = string
  description = "Dedicated kubeconfig path. Null derives ~/.kube/kind-<cluster_name>."
  default     = null
}

variable "local_images" {
  type        = set(string)
  description = "Tagged images already built or pulled into local Docker."
  default     = ["example/app:dev"]
  nullable    = false
}

locals {
  kubeconfig_path = pathexpand(var.kubeconfig_path != null ? var.kubeconfig_path : "~/.kube/kind-${var.cluster_name}")
}

# 3. Load application images that already exist in the same local Docker daemon.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=v0.2.0"

  kind_cluster_name        = var.cluster_name
  kind_cluster_config_path = local.kubeconfig_path
  # Use a new tag for each build; loading does not pull missing images.
  local_images = var.local_images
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
