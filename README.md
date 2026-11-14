# kind-cluster-terraform

Terraform modules for local Kubernetes development with Kind (Kubernetes in Docker). The repository root can also run one cluster. Use this project for development and testing, not production workloads.

## Features

- Configurable control-plane nodes and worker nodes.
- Kubernetes feature gates, runtime configuration, and kubeadm patches.
- Host mounts and local application image loading.
- Dedicated kubeconfig paths and canonical context outputs.
- An optional [shared controller](modules/cloud-provider-kind) for networking.
- [Runnable examples](examples/README.md), including Kubernetes alpha/source builds.

> [!WARNING]
> Cluster replacement and destruction delete workloads and node-local data. A Terraform state backup is not a workload backup.
> There is no automatic state migration. Before you use old state, follow the [replacement procedure](docs/user-guide.md#upgrade-or-replace-a-cluster).

## Basic example

Configure the Kind and Random providers as shown in [the basic example](examples/basic/versions.tf). Then call [the cluster module](modules/kind-cluster):

```hcl
module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster"

  kind_cluster_name        = "dev"
  kind_cluster_config_path = pathexpand("~/.kube/kind-dev")
}
```

For reproducible use, append `?ref=<reviewed-release-tag>` after you select an actual published release. An unpinned source uses the default branch. Do not assume that a placeholder release tag exists.

To run the repository root, follow the [user guide](docs/user-guide.md). Review the plan before you apply it. **`make up` and `make down` auto-approve** and can replace or destroy infrastructure. Do not use these commands to bypass plan review.

## Documentation

- [Configuration reference](docs/reference.md): inputs, outputs, and requirements.
- [User guide](docs/user-guide.md): repository layout, root commands, and procedures.
- [Example index](examples/README.md): independent module configurations.
- [Compatibility and verification](docs/compatibility.md).
- [Release procedure](docs/releases.md).
- [Configuration templates](config/README.md).
- [Changelog](CHANGELOG.md).

## Credits

Thanks to the maintainers and contributors of these Terraform provider projects:

- [Kind provider (`tehcyx/kind`)](https://github.com/tehcyx/terraform-provider-kind): creates Kind clusters and loads local application images.
- [Docker provider (`kreuzwerker/docker`)](https://github.com/kreuzwerker/terraform-provider-docker): manages the Docker image and container for the shared controller.
