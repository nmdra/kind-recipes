# Configuration templates

`terraform.tfvars.example` is a sample for the repository root. OpenTofu keeps the `terraform.tfvars` name and does not load variables from this directory.

From the repository root:

```bash
if [ ! -e terraform.tfvars ]; then
  cp config/terraform.tfvars.example terraform.tfvars
fi
```

Edit the private copy before planning. Use a dedicated kubeconfig path. Do not commit tfvars, state, plans, or kubeconfig credentials. See the [user guide](../docs/user-guide.md#create-your-first-cluster).
