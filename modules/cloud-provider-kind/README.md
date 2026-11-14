# Cloud-provider-kind controller module

This module creates one `docker_image.cloud_provider` and one `docker_container.cloud_provider`. Neither resource uses `count`. The container has the fixed name `cloud-provider-kind`. It uses the `kind` network and restarts on failure.

**Singleton scope:** run at most one controller per local Docker daemon/Kind network. One shared controller can serve multiple Kind clusters. Do not create one instance of this module for each cluster. The Kind network must exist first.

The calling root configures `kreuzwerker/docker`. There are no child provider blocks or provisioners. This module supports module-level `depends_on`, `count`, and `for_each`. However, multiple controller instances on the same daemon conflict. See the [networking recipe](../../recipes/networking/README.md) for cluster-before-controller ordering. Its annotated `main.tf` keeps requirements, providers, variables, module calls, and outputs together. This single-file pattern is for recipe consumers, not the reusable module implementation.

## Inputs

| Input | Default | Meaning |
| --- | --- | --- |
| `cloud_provider_kind_image` | `registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0` | Nonblank controller image |
| `cloud_provider_kind_gateway_channel` | `standard` | `standard`, `experimental`, or `disabled`; disabling Gateway also disables bundled Ingress translation |
| `docker_socket_path` | `/var/run/docker.sock` | Nonblank local host Docker socket path |

All inputs have `nullable = false`. No outputs expose credentials.

## Local Docker and security

This module supports only local Docker. Set the root Docker provider host to the same socket used by `docker_socket_path`. The module mounts the host socket at `/var/run/docker.sock` inside the controller. This socket mount does not support remote Docker hosts, SSH connections, or TCP endpoints.

Access to the Docker socket grants broad control over the host. Run this controller only on a trusted development host. The controller is independent of cluster kubeconfig management. If you use this module with the Kind cluster module, the provider can have kubeconfig side effects. Use a dedicated kubeconfig path for each cluster. Check for changes to ambient kubeconfig files.

Terraform `~> 1.15.0`, Docker provider `~> 4.6.0`.
