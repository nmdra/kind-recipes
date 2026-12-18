# Kind cluster module

This module creates one Kind cluster. It can also load images from local Docker into every node. The calling root configures the `tehcyx/kind` and `hashicorp/random` providers. This module has no provider blocks or provisioners. It does not require a Docker provider. It supports module `for_each`, `count`, and `depends_on`.

```hcl
# Calling-root snippet. Full recipes also declare requirements and providers.
module "cluster" {
  source = "../../modules/kind-cluster"

  kind_cluster_name        = "dev"
  kind_cluster_config_path = pathexpand("~/.kube/kind-dev")
}
```

## Inputs

- `kind_cluster_config_path`: required dedicated kubeconfig path. It must not be blank. Use a unique absolute path per cluster. The module expands `~`; do not use a shared `~/.kube/config`.
- `kind_cluster_name`: defaults to `""`, which causes the module to generate a random name. Explicit names must be lowercase DNS labels, at most 63 characters. The module does not add the `-ing` suffix.
- `kind_cluster_node_image`: tagged node image, default `kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5`.
- `worker_node_count`: nonnegative integer, default `1`.
- `control_plane_node_count`: positive integer, default `1`.
- `local_images`: set of nonblank local image references, default `[]`. The images must already exist in local Docker. If you rebuild an image with the same tag, the module does not load it again. Explicitly replace the matching `kind_load.local_images` instance.
- `feature_gates`: `map(bool)`, default `{}`. The module applies this input directly. There is no enable flag.
- `runtime_config`: `map(string)`, default `{}`. The module applies this input directly. There is no enable flag.
- `kubeadm_config_patches`: list of nonblank patches applied to every node, default `[]`.
- `extra_mounts`: list of objects with `host_path`, `container_path`, optional `read_only` (default `false`), `propagation`, and `selinux_relabel`, default `[]`. Paths must be nonblank.
- `ingress_port_mappings`: list of `{container_port, host_port, protocol}`, default `[]`. Ports must be integers from 1 to 65535. TCP/UDP values are not case-sensitive. The module converts them to uppercase. Mappings apply only to the first control-plane node. Use distinct host ports for separate clusters.

All top-level inputs have `nullable = false`. The module keeps the resource addresses `random_pet.cluster`, `kind_cluster.default`, and `kind_load.local_images`.

## Outputs and side effects

`cluster_name`, `cluster_context`, and `kubeconfig_path` come from the cluster resource. There are no credential outputs. `cluster_context` is the canonical context from the provider. It is not a custom short-name alias.

The module does not run kubectl, rename contexts, or perform custom kubeconfig cleanup. The Kind provider can have kubeconfig side effects. These can include changes to ambient kubeconfig files or the current context. A dedicated kubeconfig path does not guarantee isolation. Check your kubeconfig before and after use.

The optional shared controller is in a separate module at `../cloud-provider-kind`. Run at most one controller per local Docker daemon/Kind network, not one per cluster. See the [networking recipe](../../recipes/networking/README.md). Each recipe keeps requirements, providers, variables, module calls, and outputs in one annotated `main.tofu`. The reusable modules keep their existing implementation files. Tracked mock-provider tests in [`tests/`](../../tests) exercise this module without Docker or Kubernetes.

OpenTofu `~> 1.13.12`, Kind provider `~> 0.13.0`, random provider `~> 3.9.1`.
