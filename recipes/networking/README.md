# Networking recipe

This recipe creates one Kind cluster with HTTP and HTTPS mappings on host ports 30082 and 30443. It shows how lowercase protocols become uppercase. One shared cloud-provider-kind controller starts after the cluster through module-level `depends_on`. The root Docker provider uses the local socket mounted by the controller.

The annotated [main.tofu](main.tofu) contains the versions, providers, module calls, and outputs. Copy the whole recipe directory; no other OpenTofu configuration file is required.

Run commands from this directory:

```sh
# Download the Git module and providers without creating a cluster.
tofu init -backend=false -lockfile=readonly
# Check the single-file OpenTofu configuration.
tofu validate
```

Create resources only if you choose to do so. Review the configuration. Run `tofu plan` yourself. After approval, run `tofu apply`. The apply command creates local Docker resources. Run `tofu destroy` only when you intend to remove this recipe's resources.

This recipe configures providers and pins the module source to the `v0.2.0` release tag. See [module sourcing](../README.md#module-sources) for tag publication and local branch validation. OpenTofu and provider version constraints match the child modules. Outputs contain only cluster names, canonical contexts, and dedicated kubeconfig paths, not credentials. Create the parent `~/.kube` directory if needed. Keep these kubeconfig files private.

Each recipe uses a dedicated kubeconfig path. The module has no kubectl provisioners or custom context aliases. However, the Kind provider can have kubeconfig side effects. Inspect ambient kubeconfig files and the current context before and after use. Dedicated paths do not guarantee isolation.

Controller scope is one shared controller instance per local Docker daemon/Kind network. Clusters share this controller. Only the networking recipe starts a controller. Do not start it if another controller already owns the default `cloud-provider-kind` container name. The controller's local socket mount does not support remote Docker.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-networking` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `http_host_port` | `30082` | Host TCP port mapped to node port 80 |
| `https_host_port` | `30443` | Host TCP port mapped to node port 443 |
| `docker_host` | `unix:///var/run/docker.sock` | Local Unix Docker endpoint for both the Docker provider and the controller socket mount |

`docker_socket_path` is derived by stripping `unix://` from `docker_host`, so the provider and controller cannot silently point at different local daemons. Use the Docker Desktop or rootless socket path when applicable, for example `-var="docker_host=unix:///run/user/1000/docker.sock"`. A non-local endpoint fails controller validation; remote Docker daemons are unsupported. Override only one controller per daemon.
