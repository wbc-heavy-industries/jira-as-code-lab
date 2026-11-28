# ---------------------------------------------------------------------------
# Remote state: HCP Terraform (free tier)
# ---------------------------------------------------------------------------
# One workspace per stack. The two stacks must never share state: they manage
# different Jira objects and a shared lock would serialise every CI run.
#
# Execution mode on the workspace MUST be "Local" -- this repo runs Terraform in
# GitHub Actions and uses HCP only for state storage and locking. With the
# default "Remote" mode, HCP would try to run the plan itself and would not have
# the ATLASSIAN_* environment variables.
#
# TODO: replace <HCP_ORG> with your HCP Terraform organization name, then run
# `terraform login` once.
terraform {
  cloud {
    organization = "<HCP_ORG>"

    workspaces {
      name = "jira-lab-gothub97"
    }
  }
}

# ---------------------------------------------------------------------------
# Alternative: S3 + DynamoDB
# ---------------------------------------------------------------------------
# Swap the `cloud` block above for this if you would rather keep state in AWS.
# `use_lockfile` is the modern S3-native lock (Terraform >= 1.10); the
# `dynamodb_table` line is the older mechanism, kept here for 1.7-1.9.
#
# terraform {
#   backend "s3" {
#     bucket       = "wbc-tfstate-jira-lab"
#     key          = "stacks/gothub97/terraform.tfstate"
#     region       = "us-west-2"
#     encrypt      = true
#     kms_key_id   = "alias/tfstate"
#     use_lockfile = true
#
#     # Terraform < 1.10 -- DynamoDB table with a "LockID" string hash key:
#     # dynamodb_table = "wbc-tfstate-locks"
#   }
# }
#
# ---------------------------------------------------------------------------
# Local state (demo-only fallback)
# ---------------------------------------------------------------------------
# No locking, and the state file would be gitignored and easy to lose. Use this
# only to rehearse before the HCP workspaces exist:
#
#   terraform init -backend=false
