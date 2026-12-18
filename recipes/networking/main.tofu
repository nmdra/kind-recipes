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
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 4.6.0"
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
  default     = "example-networking"
  nullable    = false
}

variable "kubeconfig_path" {
  type        = string
  description = "Dedicated kubeconfig path. Null derives ~/.kube/kind-<cluster_name>."
  default     = null
}

variable "http_host_port" {
  type        = number
  description = "Host TCP port mapped to node port 80 on the first control-plane node."
  default     = 30082
  nullable    = false
}

variable "https_host_port" {
  type        = number
  description = "Host TCP port mapped to node port 443 on the first control-plane node."
  default     = 30443
  nullable    = false
}

variable "docker_host" {
  type        = string
  description = "Local Unix Docker endpoint used by both the Docker provider and the controller socket mount."
  default     = "unix:///var/run/docker.sock"
  nullable    = false
}

locals {
  kubeconfig_path    = pathexpand(var.kubeconfig_path != null ? var.kubeconfig_path : "~/.kube/kind-${var.cluster_name}")
  docker_socket_path = trimprefix(var.docker_host, "unix://")
}

# Local Docker only. The controller mounts the socket derived from this endpoint.
provider "docker" {
  host = var.docker_host
}

# 3. Create the cluster before its one shared cloud-provider-kind controller.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=v0.2.0"

  kind_cluster_name        = var.cluster_name
  kind_cluster_config_path = local.kubeconfig_path
  # These node ports do not expose the controller's Envoy proxies.
  ingress_port_mappings = [
    { container_port = 80, host_port = var.http_host_port, protocol = "tcp" },
    { container_port = 443, host_port = var.https_host_port, protocol = "tcp" }
  ]
}

# One controller serves all Kind clusters on this local Docker daemon.
# Module-level depends_on works because neither child configures a provider.
module "cloud_provider" {
  source             = "git::https://github.com/nmdra/kind-recipes.git//modules/cloud-provider-kind?ref=v0.2.0"
  depends_on         = [module.cluster]
  docker_socket_path = local.docker_socket_path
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
