variable "kind_cluster_name" {
  type        = string
  description = "Cluster name, or an empty string to generate a random name. No suffix is added."
  default     = ""
  nullable    = false

  validation {
    condition     = var.kind_cluster_name == "" || (length(var.kind_cluster_name) <= 63 && can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.kind_cluster_name)))
    error_message = "Cluster name must be empty or a lowercase DNS label of at most 63 characters."
  }
}

variable "kind_cluster_node_image" {
  type        = string
  description = "Tagged Kind node image, optionally pinned by SHA256 digest."
  default     = "kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5"
  nullable    = false

  validation {
    condition     = can(regex("^([a-zA-Z0-9.-]+:[0-9]+/)?[a-zA-Z0-9._-]+(/[a-zA-Z0-9._-]+)*:[a-zA-Z0-9_][a-zA-Z0-9_.-]{0,127}(@sha256:[a-fA-F0-9]{64})?$", var.kind_cluster_node_image))
    error_message = "Use a tagged image reference, optionally pinned with @sha256:<64 hex digits>."
  }
}

variable "kind_cluster_config_path" {
  type        = string
  description = "Required dedicated kubeconfig file path for this cluster. Use a unique absolute path per cluster; ~ is expanded."
  nullable    = false

  validation {
    condition     = trimspace(var.kind_cluster_config_path) != ""
    error_message = "A nonblank, dedicated kubeconfig path is required."
  }
}

variable "worker_node_count" {
  type        = number
  description = "Number of worker nodes."
  default     = 1
  nullable    = false

  validation {
    condition     = var.worker_node_count >= 0 && floor(var.worker_node_count) == var.worker_node_count
    error_message = "Worker node count must be a nonnegative integer."
  }
}

variable "control_plane_node_count" {
  type        = number
  description = "Number of control-plane nodes."
  default     = 1
  nullable    = false

  validation {
    condition     = var.control_plane_node_count >= 1 && floor(var.control_plane_node_count) == var.control_plane_node_count
    error_message = "Control-plane node count must be a positive integer."
  }
}

variable "local_images" {
  type        = set(string)
  description = "Images already in local Docker to load into every node. Rebuilt tags require explicit replacement."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for image in var.local_images : try(trimspace(image) != "", false)])
    error_message = "Each local image must be a nonblank image reference."
  }
}

variable "feature_gates" {
  type        = map(bool)
  description = "Kubernetes feature gates, applied directly without an enable flag."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for name, enabled in var.feature_gates : trimspace(name) != "" && enabled != null])
    error_message = "Feature gate names must be nonblank and values must not be null."
  }
}

variable "runtime_config" {
  type        = map(string)
  description = "Kubernetes runtime configuration, applied directly without an enable flag."
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for name, value in var.runtime_config : trimspace(name) != "" && try(trimspace(value) != "", false)])
    error_message = "Runtime configuration names and values must be nonblank."
  }
}

variable "kubeadm_config_patches" {
  type        = list(string)
  description = "Kubeadm configuration patches applied to every node."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for patch in var.kubeadm_config_patches : try(trimspace(patch) != "", false)])
    error_message = "Kubeadm patches must be nonblank."
  }
}

variable "extra_mounts" {
  type = list(object({
    host_path       = string
    container_path  = string
    read_only       = optional(bool, false)
    propagation     = optional(string)
    selinux_relabel = optional(bool)
  }))
  description = "Extra mounts applied to every node."
  default     = []
  nullable    = false

  validation {
    condition = alltrue([for mount in var.extra_mounts : try(
      trimspace(mount.host_path) != "" && trimspace(mount.container_path) != "" &&
      (mount.propagation == null ? true : contains(["None", "HostToContainer", "Bidirectional"], mount.propagation)), false
    )])
    error_message = "Mount paths must be nonblank; propagation must be None, HostToContainer, Bidirectional, or null."
  }
}

variable "ingress_port_mappings" {
  type = list(object({
    container_port = number
    host_port      = number
    protocol       = string
  }))
  description = "Port mappings on the first control-plane node only. Protocol is normalized to uppercase."
  default     = []
  nullable    = false

  validation {
    condition = alltrue([for mapping in var.ingress_port_mappings : try(
      mapping.container_port >= 1 && mapping.container_port <= 65535 && floor(mapping.container_port) == mapping.container_port &&
      mapping.host_port >= 1 && mapping.host_port <= 65535 && floor(mapping.host_port) == mapping.host_port &&
      contains(["TCP", "UDP"], upper(mapping.protocol)), false
    )])
    error_message = "Ports must be integers from 1 to 65535 and protocol must be TCP or UDP (case-insensitive)."
  }

  validation {
    condition     = try(length(distinct([for mapping in var.ingress_port_mappings : "${mapping.host_port}/${upper(mapping.protocol)}"])) == length(var.ingress_port_mappings), false)
    error_message = "Each host port and protocol combination must be unique."
  }
}
