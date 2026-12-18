# Kind cluster module

Creates one Kind cluster and can load local Docker images into every node. The calling root configures `tehcyx/kind` and `hashicorp/random`; this module has no provider blocks or provisioners. It supports module `for_each`, `count`, and `depends_on`.

```hcl
module "cluster" {
  source = "../../modules/kind-cluster"

  kind_cluster_name        = "dev"
  kind_cluster_config_path = pathexpand("~/.kube/kind-dev")
}
```

## Inputs

- `kind_cluster_config_path`: required nonblank kubeconfig path. Use a unique absolute path per cluster. `~` is expanded; do not use `~/.kube/config`.
- `kind_cluster_name`: default `""` generates a random name. Explicit names must be lowercase DNS labels, at most 63 characters. No `-ing` suffix is added.
- `kind_cluster_node_image`: default `kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5`. Requires a tag.
- `worker_node_count`: nonnegative integer, default `1`.
- `control_plane_node_count`: positive integer, default `1`.
- `local_images`: set of nonblank local image references, default `[]`. Images must exist in local Docker. Rebuilding a tag does not trigger another load; replace the matching `kind_load.local_images` instance.
- `feature_gates`: `map(bool)`, default `{}`, applied directly.
- `runtime_config`: `map(string)`, default `{}`, applied directly.
- `kubeadm_config_patches`: list of nonblank patches applied to every node, default `[]`.
- `extra_mounts`: list of `{host_path, container_path, read_only, propagation, selinux_relabel}`, default `[]`. Paths must be nonblank; `read_only` defaults to `false`.
- `ingress_port_mappings`: list of `{container_port, host_port, protocol}`, default `[]`. Ports must be whole numbers from 1 to 65535. Protocol values are converted to uppercase. Mappings apply only to the first control-plane node.

All inputs have `nullable = false`. Resource addresses remain `random_pet.cluster`, `kind_cluster.default`, and `kind_load.local_images`.

## Outputs and kubeconfig

`cluster_name`, `cluster_context`, and `kubeconfig_path` come from the cluster resource. There are no credential outputs. `cluster_context` is the provider's canonical context, not a custom alias.

The module does not run kubectl, rename contexts, or clean up kubeconfigs. The provider can still modify ambient kubeconfig files or the current context. Check your kubeconfig before and after use.

The shared controller lives in [`../cloud-provider-kind`](../cloud-provider-kind). Run at most one controller per local Docker daemon, not one per cluster. See the [networking recipe](../../recipes/networking/README.md) and [tests](../../tests).

OpenTofu `~> 1.13.12`, Kind provider `~> 0.13.0`, Random provider `~> 3.9.1`.
