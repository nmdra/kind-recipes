# Cloud-provider-kind controller module

This module creates one `docker_image.cloud_provider` and one `docker_container.cloud_provider`. Neither resource uses `count`. The container name defaults to `cloud-provider-kind` and is configurable with `container_name`. It uses the `kind` network and restarts on failure.

**Singleton scope:** run at most one controller per local Docker daemon/Kind network. One shared controller can serve multiple Kind clusters. Do not create one instance of this module for each cluster. The Kind network must exist first. Multiple controller instances on the same daemon conflict even if they use different names.

The calling root configures `kreuzwerker/docker`. There are no child provider blocks or provisioners. This module supports module-level `depends_on`, `count`, and `for_each`. See the [networking recipe](../../recipes/networking/README.md) for cluster-before-controller ordering. Its annotated `main.tofu` keeps requirements, providers, variables, module calls, and outputs together. This single-file pattern is for recipe consumers, not the reusable module implementation.

## Inputs

| Input | Default | Meaning |
| --- | --- | --- |
| `container_name` | `cloud-provider-kind` | Nonblank Docker container name for the shared controller |
| `cloud_provider_kind_image` | `registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0` | Nonblank controller image |
| `cloud_provider_kind_gateway_channel` | `standard` | `standard`, `experimental`, or `disabled`; disabling Gateway also disables bundled Ingress translation |
| `docker_socket_path` | `/var/run/docker.sock` | Absolute local host Docker socket path; remote endpoints are rejected |

## Outputs

- `container_name`: managed Docker container name.
- `container_id`: managed Docker container ID.

All inputs have `nullable = false`. No outputs expose credentials.

## Local Docker and security

This module supports only local Docker. Set the calling root's Docker provider host to the same local daemon socket. The module mounts the host socket at `/var/run/docker.sock` inside the controller. `docker_socket_path` must be an absolute host path and must not be a remote TCP or SSH endpoint.

The root wrapper and the networking recipe derive `docker_socket_path` from their `docker_host` value when the controller is enabled. The root wrapper passes a valid placeholder when the controller is disabled so unrelated remote Docker provider settings still validate; enabling the controller with a non-local endpoint fails validation.

Access to the Docker socket grants broad control over the host. Run this controller only on a trusted development host. The controller is independent of cluster kubeconfig management. If you use this module with the Kind cluster module, the provider can have kubeconfig side effects. Use a dedicated kubeconfig path for each cluster. Check for changes to ambient kubeconfig files.

OpenTofu `~> 1.13.12`, Docker provider `~> 4.6.0`.
