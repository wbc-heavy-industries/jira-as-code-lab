# ---------------------------------------------------------------------------
# Import blocks -- adopting objects that already exist in Jira
# ---------------------------------------------------------------------------
# Config-driven import (Terraform >= 1.7). Uncomment a block, fill in the `id`,
# then:
#
#   terraform plan -generate-config-out=generated.tf   # inspect first
#   terraform plan                                     # expect "1 to import"
#   terraform apply                                    # on merge, via CI
#
# Delete the block once the import has applied and been merged.
#
# ID formats differ from the procorp stack in two places worth noting: groups
# import by UUID here (by name there), and workflows import by entity UUID.

# --- Project ----------------------------------------------------------------
# ID format: the project KEY.
#
# import {
#   to = atlassian_jira_project.sandbox
#   id = "TFGOT"
# }

# --- Group ------------------------------------------------------------------
# ID format: the group UUID -- NOT the name. Find it with:
#   curl -u "$ATLASSIAN_EMAIL:$ATLASSIAN_API_TOKEN" \
#     "$ATLASSIAN_URL/rest/api/3/groups/picker?query=tf-lab-approvers"
#
# import {
#   to = atlassian_jira_group.approvers
#   id = "00000000-0000-0000-0000-000000000000"
# }

# --- Group membership -------------------------------------------------------
# ID format: "<group_uuid>/<account_id>".
#
# import {
#   to = atlassian_jira_group_membership.approvers["712020:066fe7da-4d33-4074-9529-3dff7a2d0ba9"]
#   id = "00000000-0000-0000-0000-000000000000/712020:066fe7da-4d33-4074-9529-3dff7a2d0ba9"
# }

# --- Issue types ------------------------------------------------------------
# ID format: the numeric issue type ID.
#
# import {
#   to = atlassian_jira_issue_type.baseline["access_request"]
#   id = "10100"
# }
#
# import {
#   to = atlassian_jira_issue_type.baseline["access_review"]
#   id = "10101"
# }

# --- Custom field -----------------------------------------------------------
# ID format: the full field ID including the prefix.
#
# import {
#   to = atlassian_jira_field.data_classification
#   id = "customfield_10050"
# }

# --- Permission scheme ------------------------------------------------------
# ID format: the numeric scheme ID.
#
# import {
#   to = atlassian_jira_permission_scheme.baseline
#   id = "10300"
# }

# --- Project -> permission scheme attachment --------------------------------
# ID format: the project KEY.
#
# import {
#   to = atlassian_jira_project_permission_scheme.sandbox
#   id = "TFGOT"
# }

# --- Workflow ---------------------------------------------------------------
# ID format: the workflow ENTITY ID (UUID), not the name. Find it with:
#   curl -u "$ATLASSIAN_EMAIL:$ATLASSIAN_API_TOKEN" \
#     -X POST "$ATLASSIAN_URL/rest/api/3/workflows/search" \
#     -H 'Content-Type: application/json' -d '{}'
#
# import {
#   to = atlassian_jira_workflow.access_review
#   id = "00000000-0000-0000-0000-000000000000"
# }

# --- Workflow scheme --------------------------------------------------------
# ID format: the numeric scheme ID.
#
# import {
#   to = atlassian_jira_workflow_scheme.baseline
#   id = "10400"
# }
