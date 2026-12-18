# Kind Recipes

OpenTofu modules for local Kubernetes development with Kind (Kubernetes in Docker). The repository root can also run one cluster. Use this project for development and testing, not production workloads.

## Features

- Configurable control-plane nodes and worker nodes.
- Kubernetes feature gates, runtime configuration, and kubeadm patches.
- Host mounts and local application image loading.
- Dedicated kubeconfig paths and canonical context outputs.
- An optional [shared controller](modules/cloud-provider-kind) for networking.
- [Single-file recipes](recipes/README.md), including Kubernetes alpha/source builds, with pinned module releases and environment overrides.
- [Mock-provider tests](tests) and GitHub Actions validation.

> [!WARNING]
> Cluster replacement and destruction delete workloads and node-local data. An OpenTofu state backup is not a workload backup.
> There is no automatic state migration. Before you use old state, follow the [replacement procedure](docs/user-guide.md#upgrade-or-replace-a-cluster) and the [Terraform migration notes](docs/user-guide.md#migrate-from-terraform-to-opentofu).

## Basic example

In a new directory, save this complete configuration as `main.tofu`. No separate provider, version, or output file is needed. The `terraform {}` block name is retained because OpenTofu uses it.

```hcl
# 1. Select the OpenTofu and provider versions required by the module.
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

# 2. Configure providers in this file, not in separate provider files.
provider "kind" {}
provider "random" {}

# 3. Create the cluster with the reusable Git module pinned to a release tag.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=v0.2.0"

  # Use a distinct name and a dedicated kubeconfig file.
  kind_cluster_name        = "dev"
  kind_cluster_config_path = pathexpand("~/.kube/kind-dev")
}
```

Run these commands from that directory:

```bash
# Create the parent directory for the dedicated kubeconfig file.
mkdir -p "$HOME/.kube"
# Download the module and providers, then check the configuration.
tofu init
tofu validate
# Review the plan. Apply only after approval.
tofu plan
tofu apply
```

The recipes in this repository pin module sources to the `v0.2.0` release tag. Publish that reviewed tag from the release commit before standalone recipe initialization from GitHub; CI validates recipes against the current local modules by substituting the pinned sources. Until then, [validate recipes locally](recipes/README.md#module-sources) instead of using the GitHub tag. Never replace a release tag with `?ref=main` in documentation or configuration.

To run the repository root, follow the [user guide](docs/user-guide.md). `make up` and `make down` now ask for approval by default. Only `AUTO_APPROVE=1` enables unattended apply or destroy, so do not use it to bypass plan review. The make targets use `tofu` and no longer invoke TFLint.

The legacy names `terraform.tfvars`, `terraform.tfstate`, `.terraform.lock.hcl`, and `.terraform/` are retained because OpenTofu uses them. Configuration files use `.tofu`; Terraform cannot read the renamed configuration.

## Documentation

- [Configuration reference](docs/reference.md): inputs, outputs, and requirements.
- [User guide](docs/user-guide.md): repository layout, root commands, migration, and procedures.
- [Recipe index](recipes/README.md): annotated, single-file module configurations.
- [Compatibility and verification](docs/compatibility.md).
- [Release procedure](docs/releases.md).
- [Configuration templates](config/README.md).
- [Changelog](CHANGELOG.md).

## Credits

Thanks to the maintainers and contributors of these provider projects:

- [Kind provider (`tehcyx/kind`)](https://github.com/tehcyx/terraform-provider-kind): creates Kind clusters and loads local application images.
- [Docker provider (`kreuzwerker/docker`)](https://github.com/kreuzwerker/terraform-provider-docker): manages the Docker image and container for the shared controller.
