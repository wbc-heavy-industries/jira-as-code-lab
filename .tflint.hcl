# tflint configuration -- https://github.com/terraform-linters/tflint
#
# The community Jira providers have no tflint ruleset, so this config relies on
# the built-in terraform ruleset, which checks module hygiene rather than
# provider-specific arguments. Schema errors are caught by `terraform validate`.

config {
  call_module_type = "local"
  force            = false
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# Every variable must be documented and typed.
rule "terraform_documented_variables" {
  enabled = true
}

rule "terraform_documented_outputs" {
  enabled = true
}

rule "terraform_typed_variables" {
  enabled = true
}

# Provider versions must be pinned -- both providers under test are pre-1.0 and
# make breaking changes between patch releases.
rule "terraform_required_providers" {
  enabled = true
}

rule "terraform_required_version" {
  enabled = true
}

rule "terraform_naming_convention" {
  enabled = true
  format  = "snake_case"
}

rule "terraform_standard_module_structure" {
  enabled = true
}

rule "terraform_unused_declarations" {
  enabled = true
}

rule "terraform_deprecated_interpolation" {
  enabled = true
}

rule "terraform_comment_syntax" {
  enabled = true
}
