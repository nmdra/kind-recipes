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
  default     = "example-nodeport"
  nullable    = false
}

variable "kubeconfig_path" {
  type        = string
  description = "Dedicated kubeconfig path. Null derives ~/.kube/kind-<cluster_name>."
  default     = null
}

variable "host_port" {
  type        = number
  description = "Host TCP port published for the NodePort Service. Keep it free on the Docker host."
  default     = 18080
  nullable    = false
}

locals {
  kubeconfig_path = pathexpand(var.kubeconfig_path != null ? var.kubeconfig_path : "~/.kube/kind-${var.cluster_name}")
}

# 3. Publish the optional NodePort application through a host TCP port.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=v0.2.0"

  kind_cluster_name        = var.cluster_name
  kind_cluster_config_path = local.kubeconfig_path

  # container_port must match the Service nodePort in application.yaml.
  ingress_port_mappings = [{
    container_port = 30080
    host_port      = var.host_port
    protocol       = "TCP"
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
