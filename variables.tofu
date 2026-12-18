# Thin root input layer. The child modules own validation and shared defaults.
# A null override selects the child default because those inputs are non-nullable.
# Root-only settings and the root kubeconfig path keep their own defaults here.

variable "kind_cluster_name" {
  type        = string
  description = "Cluster name override. Null uses the cluster module default."
  default     = null
}

variable "kind_cluster_node_image" {
  type        = string
  description = "Node image override. Null uses the cluster module default."
  default     = null
}

variable "local_images" {
  type        = set(string)
  description = "Local application image overrides. Null uses the cluster module default."
  default     = null
}

variable "kind_cluster_config_path" {
  type        = string
  description = "Dedicated kubeconfig path for this root wrapper. Validated by the cluster module."
  default     = "~/.kube/kind-terraform"
  nullable    = false
}

variable "worker_node_count" {
  type        = number
  description = "Worker node count override. Null uses the cluster module default."
  default     = null
}

variable "control_plane_node_count" {
  type        = number
  description = "Control-plane node count override. Null uses the cluster module default."
  default     = null
}

variable "feature_gates" {
  type        = map(bool)
  description = "Feature gate overrides. Null uses the cluster module default."
  default     = null
}

variable "runtime_config" {
  type        = map(string)
  description = "API runtime configuration overrides. Null uses the cluster module default."
  default     = null
}

variable "enable_ingress_lb" {
  type        = bool
  description = "Create the shared cloud-provider-kind controller from this root wrapper."
  default     = false
  nullable    = false
}

variable "cloud_provider_kind_image" {
  type        = string
  description = "Controller image override. Null uses the controller module default."
  default     = null
}

variable "cloud_provider_kind_gateway_channel" {
  type        = string
  description = "Gateway channel override. Null uses the controller module default."
  default     = null
}

variable "ingress_port_mappings" {
  type = list(object({
    container_port = number
    host_port      = number
    protocol       = string
  }))
  description = "Node port mapping overrides. Null uses the cluster module default."
  default     = null
}

variable "docker_host" {
  type        = string
  description = "Docker provider endpoint for this root wrapper. When the controller is enabled, its socket mount is derived from a local unix:// endpoint. Does not configure the Kind endpoint."
  default     = "unix:///var/run/docker.sock"
  nullable    = false
}

variable "kubeadm_config_patches" {
  type        = list(string)
  description = "Kubeadm patch overrides. Null uses the cluster module default."
  default     = null
}

variable "extra_mounts" {
  type = list(object({
    host_path       = string
    container_path  = string
    read_only       = optional(bool)
    propagation     = optional(string)
    selinux_relabel = optional(bool)
  }))
  description = "Node mount overrides. The cluster module supplies defaults and validation."
  default     = null
}
