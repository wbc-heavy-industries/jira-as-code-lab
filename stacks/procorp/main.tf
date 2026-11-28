# ---------------------------------------------------------------------------
# Jira-as-Code lab -- procorp-solutions/jira stack
# ---------------------------------------------------------------------------
# Desired state comes from ../../baseline/baseline.yaml, which is shared with
# stacks/gothub97. Nothing in this file should hardcode a name that belongs in
# the baseline.
#
# Work item: FL-121  |  Epic: FL-7

locals {
  baseline = yamldecode(file("${path.module}/../../baseline/baseline.yaml"))
  stack    = "procorp"

  project = local.baseline.projects[local.stack]

  # Suffix for site-global objects; "" disables namespacing. See var.namespace.
  suffix = var.namespace == "" ? "" : " (${var.namespace})"
  # Group names are slugs, so they take a slug suffix rather than " (X)".
  group_suffix = var.namespace == "" ? "" : "-${lower(var.namespace)}"

  issue_types = local.baseline.issue_types
  field       = local.baseline.custom_fields.data_classification

  approver_group_name = "${local.baseline.groups.approvers.name}${local.group_suffix}"

  # baseline.yaml members plus any extras passed in as a variable.
  approver_account_ids = distinct(concat(
    local.baseline.groups.approvers.members,
    var.approver_account_ids,
  ))

}

# ---------------------------------------------------------------------------
# Resources: intentionally not on main yet
# ---------------------------------------------------------------------------
# This root module is wired up -- provider pinned, backend configured, baseline
# decoding verified -- but it declares no resources, so `terraform apply` here
# is a no-op and the initial commit cannot touch Jira.
#
# The resource blocks arrive on the `feat/baseline` branch, so the very first
# change to live Jira configuration goes through the pull-request / plan /
# approve / apply flow this repo exists to demonstrate. See README -> "Demo
# script".
#
# Provider under test: procorp-solutions/jira
