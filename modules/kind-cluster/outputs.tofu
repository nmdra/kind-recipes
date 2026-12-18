output "kubeconfig_path" {
  description = "Path to the kubeconfig file for the Kind cluster"
  value       = kind_cluster.default.kubeconfig_path
}

output "cluster_name" {
  description = "Name of the Kind cluster"
  value       = kind_cluster.default.name
}

output "cluster_context" {
  description = "Canonical kubectl context reported by the Kind provider"
  value       = kind_cluster.default.context_name
}