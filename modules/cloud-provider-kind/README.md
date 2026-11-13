# Cloud-provider-kind controller module

Creates one `docker_image.cloud_provider` and one `docker_container.cloud_provider`. Neither resource uses `count`. The container name is fixed as `cloud-provider-kind`, uses the `kind` network, and restarts on failure.

**Singleton scope:** run at most one controller per local Docker daemon/Kind network. One controller can serve multiple Kind clusters. Do not instantiate this module once per cluster. The Kind network must exist first.

The calling root configures `kreuzwerker/docker`. There are no child provider blocks or provisioners. Module-level `depends_on`, `count`, and `for_each` are compatible, but multiple controller instances on the same daemon conflict. See `../../examples/networking` for cluster-before-controller ordering.

## Inputs

| Input | Default | Meaning |
| --- | --- | --- |
| `cloud_provider_kind_image` | `registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0` | Nonblank controller image |
| `cloud_provider_kind_gateway_channel` | `standard` | `standard`, `experimental`, or `disabled`; disabling Gateway also disables bundled Ingress translation |
| `docker_socket_path` | `/var/run/docker.sock` | Nonblank local host Docker socket path |

All inputs have `nullable = false`. No outputs expose credentials.

## Local Docker and security

Only local Docker is supported. Set the root Docker provider host to the same socket used by `docker_socket_path`. The host socket is mounted at `/var/run/docker.sock` inside the controller. Remote Docker hosts, SSH connections, and TCP endpoints are not supported by this module's socket-mount contract.

Access to the Docker socket grants broad control over the host. Run this only on a trusted development host. The controller is independent of cluster kubeconfig management. When composed with the Kind cluster module, kubeconfig provider side effects cannot be ruled out. Use dedicated kubeconfig paths and inspect ambient kubeconfig changes.

Terraform `~> 1.15.0`, Docker provider `~> 4.6.0`.
