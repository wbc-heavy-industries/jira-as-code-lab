# Outputs that depend on resources land on the `feat/baseline` branch together
# with the resources themselves. These three read only from baseline.yaml, so
# they work on a stack with nothing applied -- which makes them a quick way to
# confirm the baseline is being decoded correctly:
#
#   terraform -chdir=stacks/procorp output

output "stack" {
  description = "Which provider implementation this root module exercises."
  value       = "procorp-solutions/jira"
}

output "baseline_project_key" {
  description = "Project key this stack will manage, from baseline.yaml."
  value       = local.project.key
}

output "baseline_approver_group_name" {
  description = "Namespaced approver group name this stack will create."
  value       = local.approver_group_name
}
