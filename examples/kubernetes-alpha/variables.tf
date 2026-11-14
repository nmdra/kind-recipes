variable "kind_cluster_node_image" {
  type        = string
  description = "Required tagged node image built from a published alpha release or a pinned Kubernetes source commit, present in local Docker."
  nullable    = false
}

variable "feature_gates" {
  type        = map(bool)
  description = "Feature gates supported by this exact Kubernetes build. Alpha builds do not enable all alpha features."
  default     = {}
  nullable    = false
}

variable "runtime_config" {
  type        = map(string)
  description = "API runtime settings supported by this exact Kubernetes build."
  default     = {}
  nullable    = false
}
