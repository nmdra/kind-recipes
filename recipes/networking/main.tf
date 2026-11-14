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

# Local Docker only. This socket must match the controller's mounted socket.
provider "docker" {
  host = "unix:///var/run/docker.sock"
}

# 2. Create the cluster before its one shared cloud-provider-kind controller.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-networking"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-networking")
  # These node ports do not expose the controller's Envoy proxies.
  ingress_port_mappings = [
    { container_port = 80, host_port = 30082, protocol = "tcp" },
    { container_port = 443, host_port = 30443, protocol = "tcp" }
  ]
}

# One controller serves all Kind clusters on this local Docker daemon.
# Module-level depends_on works because neither child configures a provider.
module "cloud_provider" {
  source     = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/cloud-provider-kind?ref=main"
  depends_on = [module.cluster]
}

# 3. Use outputs to select the cluster explicitly in kubectl commands.
output "cluster_name" {
  value = module.cluster.cluster_name
}

output "cluster_context" {
  value = module.cluster.cluster_context
}

output "kubeconfig_path" {
  value = module.cluster.kubeconfig_path
}
