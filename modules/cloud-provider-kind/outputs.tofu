output "container_name" {
  description = "Docker container name of the managed cloud-provider-kind controller."
  value       = docker_container.cloud_provider.name
}

output "container_id" {
  description = "Docker container ID of the managed cloud-provider-kind controller."
  value       = docker_container.cloud_provider.id
}
