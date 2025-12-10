Here is a **fully rewritten, production-grade, detailed README.md** for your complete Terraform GitHub Organization Automation Project.
It includes:

✔ Project overview
✔ Architecture diagram (ASCII)
✔ File-by-file explanation
✔ Requirements & setup
✔ Secure secret handling
✔ Execution workflow
✔ State recovery notes
✔ Troubleshooting
✔ Best practices

Copy/paste directly into **README.md**.

---

# 🚀 GitHub Organization Automation with Terraform

### **Automated Org Management • Secure CI/CD • Teams • Permissions • Repositories • Branch Protections • Secrets**

This project manages a complete GitHub organization using **Terraform**, including:

* Organization membership (admins, developers)
* Engineering team creation and membership assignment
* Repository creation (backend-app, frontend-app, config)
* Secure Actions Secrets injection
* Team-based repository permissions
* Conditional branch protection rules (only public repos due to GitHub plan limitations)
* YAML-driven configuration
* GitHub PAT injected securely via environment variables
* State cleanup & recovery guidance

The project follows an **infrastructure-as-code** approach where the entire GitHub organization setup is reproducible, auditable, and modular.

---

# 📁 Project Structure

```
github-project/
│
├── main.tf                    # Core resources: repos, team, membership, secrets, protections
├── locals.tf                  # YAML loader, flatten logic, repo/user maps, branch protection filtering
├── variables.tf               # Terraform input variables
├── providers.tf               # GitHub provider + required provider versions
├── github-config.yaml         # Central config defining repos, visibility, users, settings
├── README.md                  # Documentation
├── state-backup-*             # (Optional) Local backups during state edits
└── terraform.tfstate          # Local / remote backend state file (ignored in GitHub)
```

---

# ⚙️ Architecture Overview

```
                   ┌──────────────────────────────┐
                   │   github-config.yaml          │
                   │  (Repos, Users, Roles, BP)    │
                   └───────────────┬──────────────┘
                                   │ yamldecode()
                                   ▼
                        ┌────────────────────┐
                        │     locals.tf      │
                        │  Builds maps/lists │
                        │    Normalizes data │
                        └─────────┬──────────┘
                                  │
                                  ▼
|──────────────────────────────── Terraform ──────────────────────────────|
                                  │
   ┌──────────────────────────────┼────────────────────────────┐
   ▼                              ▼                            ▼
github_team                github_repository        github_actions_secret
github_membership          github_team_repository   github_branch_protection
```

---

# 🧩 Key Features

### ✔ **Full GitHub Org Automation**

Everything is fully automated: team setup, repo creation, branch protections, secrets—no GUI needed.

### ✔ **Config-Driven Design (github-config.yaml)**

Change org structure by modifying a YAML config file:

* Add users
* Change roles
* Add repositories
* Modify branch protection rules
* Set visibility

### ✔ **Team-Based Permissions (Best Practice)**

User-specific collaborators were removed since GitHub rejects collaborator assignment until users manually accept org invites.

Instead:

* One team: `platform-engineering`
* All users assigned to it
* Team assigned `maintain` permission on repos
* Avoids collaborator race conditions

### ✔ **Secure GitHub Authentication**

Uses:

```bash
export TF_VAR_github_token="ghp_xxx"
export TF_VAR_repo_secret_value="secure-ci-secret"
```

No secrets appear in files.

### ✔ **Branch Protection Limited to Public Repos**

Due to your GitHub plan, private repos triggered:

```
Upgrade to GitHub Pro or make this repository public
```

So:

`branch protections only apply when repo.visibility == "public"`

This avoids Terraform apply failures.

---

# 📘 Requirements

### 1️⃣ Software

| Tool           | Version                       |
| -------------- | ----------------------------- |
| Terraform      | ≥ 1.3                         |
| Python 3       | For state patching (optional) |
| GitHub Account | Org owner                     |
| GitHub PAT     | Classic / Fine-Grained        |

### 2️⃣ GitHub Token Permissions

For **Classic PAT**, enable:

* `admin:org`
* `repo`
* `workflow`

For **Fine-grained PAT**, enable:

* “Administration: Read/Write” for org
* Repo permissions (metadata, administration, secrets)

---

# 🔐 Secure Environment Variable Setup

### Linux / macOS

```bash
export TF_VAR_github_token="ghp_xxx"
export TF_VAR_repo_secret_value="some-secret-value"
```

### PowerShell

```powershell
$env:TF_VAR_github_token="ghp_xxx"
$env:TF_VAR_repo_secret_value="super-secret"
```

These are picked up in Terraform automatically.

---

# 🛠 How to Run This Project

## Step 1 — Install dependencies

Linux:

```bash
sudo apt update
sudo apt install terraform python3 -y
```

WSL:

```bash
sudo snap install terraform
```

## Step 2 — Clone project

```bash
git clone <repo>
cd github-project
```

## Step 3 — Provide GitHub credentials

```bash
export TF_VAR_github_token="ghp_xxx"
export TF_VAR_repo_secret_value="my-ci-secret"
```

## Step 4 — Validate configuration

```bash
terraform fmt -recursive
terraform validate
```

## Step 5 — Plan

```bash
terraform plan -out=tfplan
```

## Step 6 — Apply

```bash
terraform apply tfplan
```

Voilà — your GitHub organization is now fully configured.

---

# 🧹 State Repair Procedures (Important)

If Terraform ever fails midway (e.g., user collaborator issues), use:

### Pull state

```bash
terraform state pull > state-working.json
```

### Convert UTF-16 → UTF-8 (PowerShell-created files)

```bash
iconv -f UTF-16 -t UTF-8 state-working.json > state-working-utf8.json
```

### Python cleanup script

(Used earlier to remove `github_repository_collaborator` objects):

```bash
python3 fix-state.py
```

### Push fixed state

```bash
terraform state push state-modified.json
```

---

# 🧪 Testing the Setup

After apply:

### 1. Verify team creation

GitHub → Organization → Teams → `platform-engineering`

### 2. Verify repo creation

Repos:

* backend-app
* frontend-app
* config

### 3. Verify permissions

Team → Repositories → Maintain access

### 4. Verify Actions Secrets

Each repo → Settings → Secrets → `REPO_SECRET`

### 5. Verify branch protection

Only appears for **public** repos.

---

# 🚫 Known Limitations

1. GitHub prevents certain branch-protection features on free/private repos.
2. Users must **accept organization invites** before collaborator features can work (intentionally removed here).
3. Terraform cannot wait for GitHub invitations to be accepted.
4. Fine-grained PATs may require explicit repo permissions.

---

# ✅ Best Practices

* Use GitHub teams instead of direct collaborator assignment.
* Store Terraform state in a remote backend (S3/DynamoDB or Terraform Cloud).
* Do not commit YAML with secrets.
* Rotate PAT frequently.
* Add a CI pipeline running:

  * `terraform fmt`
  * `terraform validate`
  * `terraform plan`

---

# 📦 Future Enhancements (Optional)

* GitHub OIDC → AWS or Vault → dynamic secrets
* GitHub Actions reusable workflows
* GitHub App authentication instead of PAT
* Sub-teams (security, platform, developers)
* Module-based refactoring:

```
modules/
  team/
  repos/
  users/
```

---

# 🎉 Conclusion

This project fully automates a GitHub organization using Terraform with:

* Secure authentication
* YAML-based configuration
* Protection rules
* Teams + Membership
* Repositories + Secrets
* Idempotent and reproducible state

You're now managing GitHub the way enterprises do — fully declarative.