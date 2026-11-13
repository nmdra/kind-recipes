resource "docker_image" "cloud_provider" {
  name         = var.cloud_provider_kind_image
  keep_locally = true
}

resource "docker_container" "cloud_provider" {
  image   = docker_image.cloud_provider.image_id
  name    = "cloud-provider-kind"
  command = ["--gateway-channel=${var.cloud_provider_kind_gateway_channel}"]

  network_mode = "kind"
  restart      = "on-failure"

  volumes {
    host_path      = var.docker_socket_path
    container_path = "/var/run/docker.sock"
  }
}
