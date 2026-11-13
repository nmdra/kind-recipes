# Kind cluster module

Creates one Kind cluster and optionally loads images from local Docker into every node. The calling root configures the `tehcyx/kind` and `hashicorp/random` providers. This module has no provider blocks, Docker provider requirement, or provisioners. It supports module `for_each`, `count`, and `depends_on`.

```hcl
module "cluster" {
  source = "../../modules/kind-cluster"

  kind_cluster_name        = "dev"
  kind_cluster_config_path = pathexpand("~/.kube/kind-dev")
}
```

## Inputs

- `kind_cluster_config_path`: required nonblank dedicated kubeconfig path. Use a unique absolute path per cluster. The module expands `~`; do not use a shared `~/.kube/config`.
- `kind_cluster_name`: defaults to `""`, which generates a random name. Explicit names must be lowercase DNS labels, at most 63 characters. No `-ing` suffix is added.
- `kind_cluster_node_image`: tagged node image, default `kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5`.
- `worker_node_count`: nonnegative integer, default `1`.
- `control_plane_node_count`: positive integer, default `1`.
- `local_images`: set of nonblank local image references, default `[]`. Images must already exist in local Docker. Rebuilding the same tag does not trigger loading; explicitly replace the matching `kind_load.local_images` instance.
- `feature_gates`: `map(bool)`, default `{}`. Applied directly, with no enable flag.
- `runtime_config`: `map(string)`, default `{}`. Applied directly, with no enable flag.
- `kubeadm_config_patches`: list of nonblank patches applied to every node, default `[]`.
- `extra_mounts`: list of objects with `host_path`, `container_path`, optional `read_only` (default `false`), `propagation`, and `selinux_relabel`, default `[]`. Paths must be nonblank.
- `ingress_port_mappings`: list of `{container_port, host_port, protocol}`, default `[]`. Ports must be integers from 1 to 65535. TCP/UDP are case-insensitive and normalized to uppercase. Mappings apply only to the first control-plane node. Use distinct host ports for separate clusters.

All top-level inputs have `nullable = false`. Resource addresses retain `random_pet.cluster`, `kind_cluster.default`, and `kind_load.local_images`.

## Outputs and side effects

`cluster_name`, `cluster_context`, and `kubeconfig_path` come from the cluster resource. There are no credential outputs. `cluster_context` is the canonical provider context, not a custom short-name alias.

The module does not run kubectl, rename contexts, or perform custom kubeconfig cleanup. Kubeconfig side effects from the Kind provider cannot be ruled out, including changes to ambient kubeconfig files or current context. A dedicated path is not a guarantee of isolation. Check your kubeconfig before and after use.

The optional controller is separate at `../cloud-provider-kind`. Run at most one controller per local Docker daemon/Kind network, not one per cluster. See `../../examples/networking`.

Terraform `~> 1.15.0`, Kind provider `~> 0.13.0`, random provider `~> 3.9.1`.
