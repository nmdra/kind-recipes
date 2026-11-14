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

# 2. Apply kubeadm label patches to both initial and joining nodes.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-node-labels"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-node-labels")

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
