#!/usr/bin/env python3
import json, os, sys

INPUT = "state.tfstate"
OUTPUT = "state.tfstate.modified"
BACKUP = "state.tfstate.bak"

def is_target(r):
    return (
        r.get("type") == "github_repository_collaborator"
        and r.get("name") == "repo_collaborators"
    )

# ------------------------------------------------------------------------------
# 1. Backup original state
# ------------------------------------------------------------------------------
if os.path.exists(INPUT):
    os.system(f"cp '{INPUT}' '{BACKUP}'")
    print(f"Backup written to: {BACKUP}")
else:
    print(f"ERROR: state file '{INPUT}' not found.")
    sys.exit(1)

# ------------------------------------------------------------------------------
# 2. Load BOM-safe JSON
# ------------------------------------------------------------------------------
with open(INPUT, "r", encoding="utf-8-sig") as f:
    state = json.load(f)

removed = 0

# ------------------------------------------------------------------------------
# 3. Remove from top-level resources (Terraform v1 format)
# ------------------------------------------------------------------------------
if "resources" in state:
    before = len(state["resources"])
    state["resources"] = [
        r for r in state["resources"]
        if not is_target(r)
    ]
    removed += before - len(state["resources"])

# ------------------------------------------------------------------------------
# 4. Remove from modules (Terraform 0.12/0.13 legacy format)
# ------------------------------------------------------------------------------
if "modules" in state:
    for module in state["modules"]:
        if "resources" in module:
            before = len(module["resources"])
            module["resources"] = [
                r for r in module["resources"]
                if not is_target(r)
            ]
            removed += before - len(module["resources"])

# ------------------------------------------------------------------------------
# 5. Write modified state
# ------------------------------------------------------------------------------
with open(OUTPUT, "w", encoding="utf-8") as f:
    json.dump(state, f, indent=2)

print(f"Removed {removed} collaborator resources.")
print(f"Modified state written to: {OUTPUT}")
print("\nNext step: terraform state push state.tfstate.modified")

