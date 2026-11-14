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

# 2. Set recipe inputs here or in a private terraform.tfvars file.
variable "kind_cluster_node_image" {
  type        = string
  description = "Required tagged node image built from a published alpha release or a pinned Kubernetes source commit, present in local Docker."
  nullable    = false
}

variable "feature_gates" {
  type        = map(bool)
  description = "Feature gates supported by this exact Kubernetes build. Alpha builds do not enable all alpha features."
  default     = {}
  nullable    = false
}

variable "runtime_config" {
  type        = map(string)
  description = "API runtime settings supported by this exact Kubernetes build."
  default     = {}
  nullable    = false
}

# 3. Create a single-node cluster from the custom node image built beforehand.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-kubernetes-alpha"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-kubernetes-alpha")

  # Supply an image built from alpha binaries or a pinned source commit.
  kind_cluster_node_image = var.kind_cluster_node_image
  worker_node_count       = 0
  feature_gates           = var.feature_gates
  runtime_config          = var.runtime_config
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
