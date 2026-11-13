variable "local_images" {
  type        = set(string)
  description = "Tagged images already built or pulled into local Docker."
  default     = ["example/app:dev"]
  nullable    = false
}
