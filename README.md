# Kind Recipes

OpenTofu modules for local Kubernetes clusters with Kind (Kubernetes in Docker). The repository root also runs one cluster. Use it for development and testing, not production.

## Features

- Configurable control-plane and worker nodes.
- Feature gates, runtime configuration, kubeadm patches, host mounts, and local image loading.
- Dedicated kubeconfig paths and explicit context outputs.
- Optional [shared cloud-provider-kind controller](modules/cloud-provider-kind).
- [Single-file recipes](recipes/README.md) with pinned module releases and variable overrides.
- [Mock-provider tests](tests) and GitHub Actions validation.

> [!WARNING]
> Replacement and destruction delete workloads and node-local data. A state backup is not a workload backup.
> There is no automatic state migration. Read the [replacement procedure](docs/user-guide.md#upgrade-or-replace-a-cluster) and [Terraform migration notes](docs/user-guide.md#migrate-from-terraform-to-opentofu) before using old state.

## Basic example

Save this as `main.tofu` in a new directory. The `terraform {}` block name is required by OpenTofu.

```hcl
terraform {
  required_version = "~> 1.13.12"
  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.13.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9.1"
    }
  }
}

provider "kind" {}
provider "random" {}

module "cluster" {
  source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=v0.2.0"

  kind_cluster_name        = "dev"
  kind_cluster_config_path = pathexpand("~/.kube/kind-dev")
}
```

```bash
mkdir -p "$HOME/.kube"
tofu init
tofu validate
tofu plan
# Apply only after reviewing the plan:
tofu apply
```

Recipes pin module sources to the published `v0.2.0` tag. CI validates recipes against local modules by substituting that source. Do not use `?ref=main`.

For the root wrapper, see the [user guide](docs/user-guide.md). `make up` and `make down` prompt for approval; only `AUTO_APPROVE=1` skips the prompt. TFLint is no longer used.

OpenTofu keeps the legacy names `terraform.tfvars`, `terraform.tfstate`, `.terraform.lock.hcl`, and `.terraform/`. Configuration files use `.tofu`; Terraform cannot read them.

## Documentation

- [Configuration reference](docs/reference.md)
- [User guide](docs/user-guide.md)
- [Recipe index](recipes/README.md)
- [Compatibility and verification](docs/compatibility.md)
- [Release procedure](docs/releases.md)
- [Configuration templates](config/README.md)
- [Changelog](CHANGELOG.md)

## Credits

- [Kind provider (`tehcyx/kind`)](https://github.com/tehcyx/terraform-provider-kind): creates Kind clusters and loads local images.
- [Docker provider (`kreuzwerker/docker`)](https://github.com/kreuzwerker/terraform-provider-docker): manages the shared controller container.
