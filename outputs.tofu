output "kubeconfig_path" {
  description = "Dedicated kubeconfig file path reported by the cluster resource."
  value       = module.cluster.kubeconfig_path
}

output "cluster_name" {
  description = "Name of the Kind cluster."
  value       = module.cluster.cluster_name
}

output "cluster_context" {
  description = "Canonical kubectl context reported by the Kind provider."
  value       = module.cluster.cluster_context
}
