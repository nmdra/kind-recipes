terraform {
  required_version = "~> 1.13.12"
  required_providers {
    kind   = { source = "tehcyx/kind", version = "~> 0.13.0" }
    random = { source = "hashicorp/random", version = "~> 3.9.1" }
    docker = { source = "kreuzwerker/docker", version = "~> 4.6.0" }
  }
}

provider "kind" {}
provider "random" {}
provider "docker" {}

module "clusters" {
  source   = "../../../modules/kind-cluster"
  for_each = toset(["alpha", "beta"])
  providers = {
    kind   = kind
    random = random
  }

  kind_cluster_name        = "composition-${each.key}"
  kind_cluster_config_path = "/tmp/kind-composition-${each.key}"
}

module "controller" {
  source     = "../../../modules/cloud-provider-kind"
  providers  = { docker = docker }
  depends_on = [module.clusters]
}

output "contexts" {
  value = { for key, cluster in module.clusters : key => cluster.cluster_context }
}

output "names" {
  value = { for key, cluster in module.clusters : key => cluster.cluster_name }
}

output "paths" {
  value = { for key, cluster in module.clusters : key => cluster.kubeconfig_path }
}
