# kind-cluster-terraform

Terraform modules for local Kubernetes development with Kind (Kubernetes in Docker). The repository root can also run one cluster. Use this project for development and testing, not production workloads.

## Features

- Configurable control-plane nodes and worker nodes.
- Kubernetes feature gates, runtime configuration, and kubeadm patches.
- Host mounts and local application image loading.
- Dedicated kubeconfig paths and canonical context outputs.
- An optional [shared controller](modules/cloud-provider-kind) for networking.
- [Single-file recipes](recipes/README.md), including Kubernetes alpha/source builds.

> [!WARNING]
> Cluster replacement and destruction delete workloads and node-local data. A Terraform state backup is not a workload backup.
> There is no automatic state migration. Before you use old state, follow the [replacement procedure](docs/user-guide.md#upgrade-or-replace-a-cluster).

## Basic example

In a new directory, save this complete configuration as `main.tf`. No separate provider, version, or output file is needed.

```hcl
# 1. Select the Terraform and provider versions required by the module.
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
  }
}

# 2. Configure providers in this file, not in separate provider files.
provider "kind" {}
provider "random" {}

# 3. Create the cluster with the reusable Git module.
module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster"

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
terraform init
terraform validate
# Review the plan. Apply only after approval.
terraform plan
terraform apply
```

For reproducible use, append `?ref=<reviewed-release-tag>` after you select an actual published release. An unpinned source uses the default branch. Do not assume that a placeholder release tag exists.

To run the repository root, follow the [user guide](docs/user-guide.md). Review the plan before you apply it. **`make up` and `make down` auto-approve** and can replace or destroy infrastructure. Do not use these commands to bypass plan review.

## Documentation

- [Configuration reference](docs/reference.md): inputs, outputs, and requirements.
- [User guide](docs/user-guide.md): repository layout, root commands, and procedures.
- [Recipe index](recipes/README.md): annotated, single-file module configurations.
- [Compatibility and verification](docs/compatibility.md).
- [Release procedure](docs/releases.md).
- [Configuration templates](config/README.md).
- [Changelog](CHANGELOG.md).

## Credits

Thanks to the maintainers and contributors of these Terraform provider projects:

- [Kind provider (`tehcyx/kind`)](https://github.com/tehcyx/terraform-provider-kind): creates Kind clusters and loads local application images.
- [Docker provider (`kreuzwerker/docker`)](https://github.com/kreuzwerker/terraform-provider-docker): manages the Docker image and container for the shared controller.
