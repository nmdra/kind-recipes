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
  default     = "example-node-labels"
  nullable    = false
}

variable "kubeconfig_path" {
  type        = string
  description = "Dedicated kubeconfig path. Null derives ~/.kube/kind-<cluster_name>."
  default     = null
}

locals {
  kubeconfig_path = pathexpand(var.kubeconfig_path != null ? var.kubeconfig_path : "~/.kube/kind-${var.cluster_name}")
}

# 3. Apply kubeadm label patches to both initial and joining nodes.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=v0.2.0"

  kind_cluster_name        = var.cluster_name
  kind_cluster_config_path = local.kubeconfig_path

  # Both kubeadm configurations are needed to label every node role.
  kubeadm_config_patches = [
    <<-YAML
    apiVersion: kubeadm.k8s.io/v1beta4
    kind: InitConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        - name: node-labels
          value: "example-profile=development"
    YAML
    ,
    <<-YAML
    apiVersion: kubeadm.k8s.io/v1beta4
    kind: JoinConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        - name: node-labels
          value: "example-profile=development"
    YAML
  ]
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
