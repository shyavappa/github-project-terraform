############################################
# locals.tf — robust config loader
# - accepts either:
#     * relative filename (e.g. "github-config.yaml") -> resolved as ${path.module}/github-config.yaml
#     * absolute path (Windows: C:\... or C:/..., Unix: /...) -> used as-is
############################################

locals {
  # detect if var.config_file looks like an absolute path
  # - Windows absolute path may start with drive letter + colon + backslash or forward slash: C:\... or C:/...
  # - Unix absolute path starts with /
  is_absolute_path = can(regex("(^[A-Za-z]:[\\\\/]|^/)", var.config_file))

  # choose the proper path: if absolute, use it; otherwise join with path.module
  config_path = local.is_absolute_path ? var.config_file : "${path.module}/${var.config_file}"

  # load YAML from the resolved path
  raw = yamldecode(file(local.config_path))

  ################################################
  # Basic values from YAML
  ################################################
  organization_name = local.raw.organization.name
  team_name         = local.raw.team.name

  # org-wide reusable CI contexts for branch protections
  org_ci_contexts = coalesce(local.raw.org_ci_contexts, [])

  ################################################
  # Repositories map (for for_each)
  ################################################
  repositories_map = {
    for repo in local.raw.repositories :
    repo.name => repo
  }

  ################################################
  # Users from config
  ################################################
  users = local.raw.users

  ################################################
  # Organization membership (admin / member)
  ################################################
  org_members_map = {
    for u in local.users :
    u.username => {
      username = u.username
      org_role = lookup(u, "org_role", "member")
    }
  }

  ################################################
  # Team memberships (maintainer / member)
  ################################################
  team_memberships = flatten([
    for u in local.users : [
      {
        username  = u.username
        team_role = lookup(u, "team_role", "member")
      }
    ]
  ])

  team_memberships_map = {
    for m in local.team_memberships :
    m.username => m
  }

  ################################################
  # Repo collaborators – explicit overrides from YAML
  # (Note: we generally prefer team-based permissions; collaborator defaults exist)
  ################################################
  repo_collaborators = flatten([
    for r in local.raw.repositories : [
      for c in lookup(r, "collaborators", []) : {
        repo       = r.name
        username   = c.username
        permission = lookup(c, "permission", "push")
      }
    ]
  ])

  ################################################
  # Defaults if no collaborators provided in YAML
  ################################################
  default_repo_collaborators = flatten([
    for r in local.raw.repositories : [
      for u in local.users : {
        repo       = r.name
        username   = u.username
        permission = u.username == local.raw.defaults.admin_username ? "admin" : "push"
      }
    ]
  ])

  repo_collaborators_final = (
    length(local.repo_collaborators) > 0 ?
    local.repo_collaborators :
    local.default_repo_collaborators
  )

  repo_collaborators_map = {
    for rc in local.repo_collaborators_final :
    "${rc.repo}:${rc.username}" => rc
  }

  ################################################
  # Branch protection rules (flattened per repo)
  ################################################
  protected_branches = flatten([
    for r in local.raw.repositories : [
      for bp in lookup(r, "branch_protection", [
        {
          pattern                         = "main"
          required_approving_review_count = 1
          enforce_admins                  = true
          required_status_checks          = []
        }
      ]) :
      merge(bp, { repository = r.name })
    ]
  ])

  branch_protections_map = {
    for bp in local.protected_branches :
    "${bp.repository}:${bp.pattern}" => bp
  }

  ################################################
  # New: only branch protection entries for repos that are public
  ################################################
  branch_protections_public_map = {
    for k, bp in local.branch_protections_map :
    k => bp
    if lookup(local.repositories_map, bp.repository, {}).visibility == "public"
  }
}
