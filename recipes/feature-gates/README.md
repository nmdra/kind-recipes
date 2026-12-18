# Feature gates and API runtime configuration

This recipe creates a Kind cluster with the repository's Kubernetes 1.37 scheduling profile: `GenericWorkload=true` and `scheduling.k8s.io/v1beta1=true`. Feature gates use boolean values. Runtime configuration uses strings. Both maps apply directly, without separate enable flags.

The annotated [main.tofu](main.tofu) contains the versions, providers, module calls, and outputs. Copy the whole recipe directory; no other OpenTofu configuration file is required.

This profile depends on the default node image. Check the gate names and served API versions before using another Kubernetes version. Enabling an API does not prove scheduling behavior.

## Create

Run these commands from `recipes/feature-gates`. See the [recipe index](../README.md) for provider versions, prerequisites, and safety limits. Use fresh state. Create the kubeconfig parent directory:

```bash
mkdir -p "$HOME/.kube"
# Download the Git module and providers without creating a cluster.
tofu init -backend=false -lockfile=readonly
# Check the single-file OpenTofu configuration.
tofu validate
# Review the planned changes before applying.
tofu plan
# Only after reviewing and approving the plan:
tofu apply
```

This creates local Docker infrastructure. This recipe does not start cloud-provider-kind. An existing daemon-wide controller can still watch this cluster. Changes to node configuration can replace the cluster and delete workloads and node-local data.

## Verify

Select the cluster through its outputs, not the active context:

```bash
# Read the target from this recipe's state, not the active kubectl context.
KUBECONFIG_PATH=$(tofu output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(tofu output -raw cluster_context)
kube() {
  kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" \
    --request-timeout=15s "$@"
}
kube get --raw /apis/scheduling.k8s.io/v1beta1
kube api-resources --api-group=scheduling.k8s.io
```

Expect API discovery to list the scheduling resources, including workloads and podgroups. This is a discovery check, not a workload scheduling test.

## Clean up

Back up anything you need. Then review destruction from this directory:

```bash
# Review destruction before you approve it.
tofu plan -destroy
# Only after approval:
tofu destroy
```

This destroys only resources that this recipe's state owns. Kubeconfig files and OpenTofu state can contain credentials. Keep them private and outside Git. The module has no custom context-switching provisioners. However, the provider can modify its dedicated kubeconfig.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-feature-gates` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |

The scheduling profile maps are defined in the recipe. Copy the directory and edit them if you need a different version-specific profile.
