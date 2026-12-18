variable "container_name" {
  type        = string
  description = "Docker container name for the shared controller. Keep one controller per local Docker daemon."
  default     = "cloud-provider-kind"
  nullable    = false

  validation {
    condition     = trimspace(var.container_name) != ""
    error_message = "The controller container name must be nonblank."
  }
}

variable "cloud_provider_kind_image" {
  type        = string
  description = "Cloud-provider-kind controller image."
  default     = "registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0"
  nullable    = false

  validation {
    condition     = trimspace(var.cloud_provider_kind_image) != ""
    error_message = "The controller image must be nonblank."
  }
}

variable "cloud_provider_kind_gateway_channel" {
  type        = string
  description = "Gateway API channel. Disabling Gateway also disables bundled Ingress translation."
  default     = "standard"
  nullable    = false

  validation {
    condition     = contains(["standard", "experimental", "disabled"], var.cloud_provider_kind_gateway_channel)
    error_message = "Gateway channel must be standard, experimental, or disabled."
  }
}

variable "docker_socket_path" {
  type        = string
  description = "Local host Docker socket mounted into the controller. Remote Docker daemons are not supported."
  default     = "/var/run/docker.sock"
  nullable    = false

  validation {
    condition     = startswith(var.docker_socket_path, "/")
    error_message = "The Docker socket must be an absolute local host path such as /var/run/docker.sock. Remote Docker endpoints are not supported."
  }
}
