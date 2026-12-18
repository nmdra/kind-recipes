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
    condition     = trimspace(var.docker_socket_path) != ""
    error_message = "The local Docker socket path must be nonblank."
  }
}
