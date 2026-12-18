# Networking recipe

Creates one Kind cluster with HTTP and HTTPS mappings on host ports 30082 and 30443, showing how lowercase protocols become uppercase. One shared cloud-provider-kind controller starts after the cluster via module-level `depends_on`. The Docker provider uses the local socket mounted by the controller.

The annotated [main.tofu](main.tofu) contains versions, providers, inputs, module calls, and outputs. Copy the whole directory; no other OpenTofu configuration file is needed.

```bash
tofu init -backend=false -lockfile=readonly
tofu validate
tofu plan
# Apply only after reviewing and approving:
tofu apply
```

`tofu apply` creates local Docker resources; `tofu destroy` removes them. The recipe pins both module sources to `v0.2.0`; see [module sourcing](../README.md#module-sources).

Use `cluster_context` and `kubeconfig_path` outputs for kubectl. The controller runs once per Docker daemon and watches all Kind clusters on it. Do not start a second controller or take over a container owned by another checkout. Node port or configuration changes can replace the cluster.

The controller socket is derived by stripping `unix://` from `docker_host`, keeping provider and controller on the same local daemon. For Docker Desktop or rootless Docker, set `docker_host` to that socket, for example `-var="docker_host=unix:///run/user/1000/docker.sock"`. Non-local endpoints fail controller validation; remote Docker daemons are unsupported.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-networking` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `http_host_port` | `30082` | Host TCP port mapped to node port 80 |
| `https_host_port` | `30443` | Host TCP port mapped to node port 443 |
| `docker_host` | `unix:///var/run/docker.sock` | Local Unix endpoint for the Docker provider and controller socket |

Set overrides with `TF_VAR_*`, `-var`, or private `terraform.tfvars`.
