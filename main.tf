# main.tf - resources only (provider/terraform should be in providers.tf)

#########################
# TEAM
#########################
resource "github_team" "primary" {
  name        = local.team_name
  description = "Primary engineering team managed by Terraform"
  privacy     = "closed"
}

#########################
# ORG MEMBERSHIP
#########################
resource "github_membership" "org_members" {
  for_each = local.org_members_map

  username = each.value.username
  role     = each.value.org_role
}

#########################
# TEAM MEMBERSHIP
#########################
resource "github_team_membership" "team_members" {
  for_each = local.team_memberships_map

  team_id  = github_team.primary.id
  username = each.value.username
  role     = each.value.team_role
}

#########################
# REPOSITORIES
#########################
resource "github_repository" "repos" {
  for_each = local.repositories_map

  name        = each.key
  description = lookup(each.value, "description", "")
  visibility  = lookup(each.value, "visibility", "private")

  auto_init    = true
  has_issues   = true
  has_wiki     = false
  has_projects = false

  delete_branch_on_merge = true
  archive_on_destroy     = true
}

#########################
# TEAM -> REPO PERMISSIONS
#########################
resource "github_team_repository" "team_repo_permissions" {
  for_each = github_repository.repos

  team_id    = github_team.primary.id
  repository = each.value.name
  permission = "maintain"
}

#########################
# Note: github_repository_collaborator intentionally omitted to avoid invite race errors.
# Use team-based permissions (github_team_repository) instead.
#########################

#########################
# BRANCH PROTECTIONS (only for public repos)
#########################
resource "github_branch_protection" "protected" {
  for_each = local.branch_protections_public_map

  repository_id = github_repository.repos[each.value.repository].node_id
  pattern       = each.value.pattern

  enforce_admins = lookup(each.value, "enforce_admins", true)

  required_pull_request_reviews {
    dismiss_stale_reviews           = true
    required_approving_review_count = lookup(each.value, "required_approving_review_count", 1)
  }

  required_linear_history         = lookup(each.value, "required_linear_history", true)
  require_conversation_resolution = lookup(each.value, "require_conversation_resolution", true)
  require_signed_commits          = lookup(each.value, "require_signed_commits", false)
  allows_force_pushes             = lookup(each.value, "allows_force_pushes", false)
  allows_deletions                = lookup(each.value, "allows_deletions", false)

  dynamic "required_status_checks" {
    for_each = length(coalesce(each.value.required_status_checks, [])) > 0 ? [1] : []
    content {
      strict   = true
      contexts = concat(local.org_ci_contexts, coalesce(each.value.required_status_checks, []))
    }
  }
}

#########################
# ACTIONS SECRETS (per repo)
#########################
resource "github_actions_secret" "repo_secret" {
  for_each = github_repository.repos

  repository      = each.value.name
  secret_name     = "REPO_SECRET"
  plaintext_value = var.repo_secret_value
}

#########################
# OUTPUTS
#########################
output "repo_urls" {
  value       = { for k, r in github_repository.repos : k => r.html_url }
  description = "URLs for created repositories"
}
