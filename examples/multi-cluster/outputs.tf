output "clusters" {
  description = "Cluster names, canonical contexts, and dedicated kubeconfig paths. No credentials are exposed."
  value = { for key, cluster in module.cluster : key => {
    name            = cluster.cluster_name
    context         = cluster.cluster_context
    kubeconfig_path = cluster.kubeconfig_path
  } }
}
