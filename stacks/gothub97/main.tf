# ---------------------------------------------------------------------------
# Jira-as-Code lab -- gothub97/atlassian stack
# ---------------------------------------------------------------------------
# Same desired state as stacks/procorp, read from the same
# ../../baseline/baseline.yaml. Differences between this file and the procorp
# one are provider capability differences, not intent differences -- that is
# the whole point of the comparison.
#
# Work item: FL-121  |  Epic: FL-7

locals {
  baseline = yamldecode(file("${path.module}/../../baseline/baseline.yaml"))
  stack    = "gothub97"

  project = local.baseline.projects[local.stack]

  suffix       = var.namespace == "" ? "" : " (${var.namespace})"
  group_suffix = var.namespace == "" ? "" : "-${lower(var.namespace)}"

  issue_types = local.baseline.issue_types
  field       = local.baseline.custom_fields.data_classification
  wf          = local.baseline.workflow

  approver_group_name = "${local.baseline.groups.approvers.name}${local.group_suffix}"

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
# Provider under test: gothub97/atlassian
