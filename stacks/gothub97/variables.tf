variable "namespace" {
  description = <<-EOT
    Suffix applied to every SITE-GLOBAL Jira object this stack creates (issue
    types, custom field, group, permission scheme, workflow scheme).

    Jira scopes only projects to a project. Everything else is global, so the
    procorp and gothub97 stacks would collide by name on a shared site. The
    namespace keeps them apart: "Access Request (TFPRO)" vs
    "Access Request (TFGOT)".

    Set to "" only when a single stack owns the whole site.
  EOT
  type        = string
  default     = "TFGOT"

  validation {
    condition     = can(regex("^[A-Z0-9]*$", var.namespace))
    error_message = "namespace must be uppercase letters and digits, or empty."
  }
}

variable "project_lead_account_id" {
  description = <<-EOT
    Atlassian accountId of the sandbox project lead. Defaults to the
    svc_jac_terraform service account, which is also the identity Terraform
    authenticates as.

    This is an account identifier, not a credential -- safe to commit. Find
    others with: GET /rest/api/3/user/search?query=<email>
  EOT
  type        = string
  default     = "712020:447483b8-c6bf-4e83-b340-206966ceda75"

  validation {
    condition     = length(trimspace(var.project_lead_account_id)) > 0
    error_message = "project_lead_account_id must not be empty."
  }
}

variable "approver_account_ids" {
  description = <<-EOT
    Additional Atlassian accountIds to place in the tf-lab-approvers group, on
    top of baseline.yaml -> groups.approvers.members. The two lists are
    concatenated and deduplicated.

    Use this for per-environment members; use baseline.yaml for members that
    should be reviewed as part of the desired state.
  EOT
  type        = list(string)
  default     = []
}
