## Change summary

<!-- What Jira configuration changes, and why. One or two sentences. -->

## Jira work item

<!-- Required. Link the ticket this change is traceable to. -->
- Work item: FL-
- Parent epic: [FL-7](https://washedbutclean.atlassian.net/browse/FL-7)

## Affected stacks

- [ ] `stacks/procorp` (procorp-solutions/jira)
- [ ] `stacks/gothub97` (gothub97/atlassian)
- [ ] `baseline/baseline.yaml` only (both stacks will replan)

## Plan review

- [ ] I have read the `terraform plan` comment posted by CI on this PR
- [ ] The plan contains **no** unexpected `destroy` or `replace` actions
- [ ] Resource counts in the plan match what this change intends
- [ ] No secrets, tokens or API keys appear in the diff or the plan output

> `prevent_destroy = true` is set on both sandbox projects. A plan that wants to
> replace a project will fail at apply time by design -- do not work around it by
> removing the lifecycle block. See README -> "Destroy / recreate safety".

## Rollback notes

<!-- How to undo this if the apply goes wrong. Be specific. -->
- Revert path: <!-- e.g. "revert this commit, merge, apply" -->
- Non-revertible side effects: <!-- e.g. deleted issue type loses issue data; -->
  <!-- Jira groups are site-global; removing one affects every project -->
- Manual cleanup required: <!-- none / describe -->

## Post-merge

- [ ] Approved the `jira-sandbox` environment gate so `terraform apply` ran
- [ ] Verified the change in the Jira UI
- [ ] `terraform plan` is clean on a re-run (idempotent)
