terraform {
  required_version = "~> 1.15.0"
  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.13.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9.1"
    }
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 4.6.0"
    }
  }
}

provider "kind" {}
provider "random" {}

# Local Docker only. This socket must match the controller's mounted socket.
provider "docker" {
  host = "unix:///var/run/docker.sock"
}
