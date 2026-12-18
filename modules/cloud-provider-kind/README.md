# Cloud-provider-kind controller module

Creates one `docker_image.cloud_provider` and one `docker_container.cloud_provider` with no `count`. The container joins the `kind` network and restarts on failure.

Run at most one controller per local Docker daemon/Kind network. One controller serves all Kind clusters on that daemon; multiple instances conflict even with different `container_name` values. The Kind network must exist first.

The calling root configures `kreuzwerker/docker`. The module has no provider blocks or provisioners and supports module-level `depends_on`, `count`, and `for_each`. See the [networking recipe](../../recipes/networking/README.md) for ordering.

## Inputs

| Input | Default | Meaning |
| --- | --- | --- |
| `container_name` | `cloud-provider-kind` | Nonblank container name |
| `cloud_provider_kind_image` | `registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0` | Nonblank controller image |
| `cloud_provider_kind_gateway_channel` | `standard` | `standard`, `experimental`, or `disabled`; `disabled` also turns off bundled Ingress translation |
| `docker_socket_path` | `/var/run/docker.sock` | Absolute local host Docker socket path; remote endpoints are rejected |

All inputs have `nullable = false`.

## Outputs

- `container_name`: managed container name.
- `container_id`: managed container ID.

No outputs expose credentials.

## Docker and security

Only local Docker is supported. Set the calling root's Docker provider host to the same local socket. The module mounts it at `/var/run/docker.sock` inside the controller. `docker_socket_path` must be an absolute local path, not a TCP or SSH endpoint.

The root wrapper and networking recipe derive `docker_socket_path` from `docker_host` when the controller is enabled. With the controller disabled, the root passes a placeholder so unrelated remote Docker provider settings can still validate.

Docker socket access gives broad host control. Run the controller only on a trusted development host. The Kind provider can have kubeconfig side effects; use a dedicated kubeconfig path and check ambient kubeconfig files.

OpenTofu `~> 1.13.12`, Docker provider `~> 4.6.0`.
