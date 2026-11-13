# Release procedure

Use semantic versions for reviewed releases of the reusable modules and runnable root. A release tag selects one repository revision, including both module subdirectories. Do not treat an untagged default branch as a reproducible dependency.

This page defines a process. It does not create a release or a Git tag.

## Version selection

- **Major:** incompatible public inputs, outputs, defaults, resource addresses, state expectations, provider requirements, or ownership behavior.
- **Minor:** backward-compatible module capability with unchanged existing behavior.
- **Patch:** backward-compatible corrections and documentation fixes.

The reusable-module extraction is a **breaking change**. It moves root resources into child modules, removes feature/runtime enable flags, requires a dedicated child kubeconfig path, changes root kubeconfig and static mapping defaults, and removes name suffixing and custom alias switching. Treat it as a breaking release, not a compatible refactor. Use a new major version if a stable release line exists. For a pre-1.0 project, explicitly document the breaking boundary under its published version policy; do not imply compatibility merely because the major version is zero.

There are no moved blocks, compatibility shims, or automatic migration implementation. Release notes must state that old state is unsafe for blind apply. The supported path is to back up work/data, use the prior configuration to destroy an approved disposable cluster, then start with fresh state. Expert explicit migration is outside the supported procedure.

## Prepare the release

1. Select the intended version after reviewing prior published tags. Do not invent or reuse a tag that already identifies another revision.
2. Review the module input/output contract, example roots, root wrapper, provider constraints, and documentation together. Keep the retained Terraform `~> 1.15.0`, Kind `~> 0.13.0`, Docker `~> 4.6.0`, and Random `~> 3.9.1` constraints unless a separate upgrade is approved.
3. Update the changelog/release notes with breaking behavior, supported fresh-start procedure, and known limitations. Link [compatibility evidence](compatibility.md) and [Gateway issue #3](https://github.com/nmdra/kind-cluster-terraform/issues/3).
4. Run the authorized static checks and mocked plans described in the [test guide](../test/README.md). Record exact commands, versions, results, and checks not run. Verify that examples initialize and validate with their required provider selections.
5. Run live acceptance only after separate approval for creation, replacement, fixture writes, destruction, and any daemon-wide networking activity. A release checklist does not authorize infrastructure commands.
6. Keep historical results separate from new results. If no module-layout live run occurred, say so. Full networking acceptance remains blocked unless the Gateway restart HTTP assertion actually passes with evidence. Do not hide issue #3 or claim conformance from status conditions alone.
7. Review the final diff and ensure that state, kubeconfig, private tfvars, saved plans, credentials, and raw diagnostic bundles are not included.

## Tag and publish after approval

Obtain explicit approval before a commit, tag, push, or release publication. On the reviewed release commit, create the approved version tag, preferably annotated or signed according to repository policy. Push only the approved commit/tag and publish notes that describe evidence limits. Do not retag a published version. Correct a released problem with a new version.

No tag command is required to implement the module extraction. Do not create a placeholder tag only to make examples resolve.

After publication, consumers can pin a reviewed tag:

```hcl
# Replace <published-tag> with the actual reviewed tag. This is a source template.
source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=<published-tag>"
```

Use the same reviewed tag for the controller subdirectory when combining these modules. In local examples, relative sources select the checked-out revision instead of a release tag.

## Rollback limits

A Git revert or tag change does not restore deleted Kubernetes workloads or node-local data. Restoring Terraform state does not restore infrastructure. Use a previously tested configuration/provider/node-image combination, review replacement/destruction, obtain approval, and restore application backups separately. Never point old state at a different release and assume compatibility.
