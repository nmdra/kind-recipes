# Configuration templates

`terraform.tfvars.example` is a sample for the repository root, where you can run OpenTofu. OpenTofu retains the `terraform.tfvars` file name; it does not automatically load variables from this directory.

From the repository root, copy the sample only if no private file exists:

```bash
if [ ! -e terraform.tfvars ]; then
  cp config/terraform.tfvars.example terraform.tfvars
fi
```

Review and edit the private copy before you create a plan. Use a dedicated kubeconfig path. Do not commit tfvars, state, plans, or kubeconfig credentials. See the [user guide](../docs/user-guide.md#create-your-first-cluster) for the full workflow.
