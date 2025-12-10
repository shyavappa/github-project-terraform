#!/usr/bin/env python3
"""
remove_repo_collaborators_from_state.py

Removes resources of type "github_repository_collaborator" with name "repo_collaborators"
from a Terraform state JSON file (state.tfstate) and writes a modified file
(state.tfstate.modified).

Use with care. Backups MUST exist before running.
"""
import json, sys, os, copy

IN = "state.tfstate"
OUT = "state.tfstate.modified"
BACKUP = IN + ".bak"

def remove_matching_resources(module_obj):
    """
    Given a module object (dict) that may contain "resources" and "child_modules",
    remove any resource where type == github_repository_collaborator and name == repo_collaborators.
    Return count of removed resources.
    """
    removed = 0
    # remove from module_obj["resources"] if present
    if "resources" in module_obj and isinstance(module_obj["resources"], list):
        before = len(module_obj["resources"])
        module_obj["resources"] = [
            r for r in module_obj["resources"]
            if not (r.get("type") == "github_repository_collaborator" and r.get("name") == "repo_collaborators")
        ]
        removed += before - len(module_obj["resources"])
    # recurse into child_modules (older Terraform states)
    if "child_modules" in module_obj and isinstance(module_obj["child_modules"], list):
        for child in module_obj["child_modules"]:
            removed += remove_matching_resources(child)
    return removed

def main():
    if not os.path.exists(IN):
        print("Error: input state file not found:", IN)
        sys.exit(2)

    # make backup
    if not os.path.exists(BACKUP):
        os.rename(IN, BACKUP)
        print("Backed up original:", BACKUP)
        # read from backup now
        with open(BACKUP, "r", encoding="utf-8") as f:
            state = json.load(f)
    else:
        # if backup already exists, read IN directly
        with open(IN, "r", encoding="utf-8") as f:
            state = json.load(f)

    # Work on a deep copy to be safe
    new_state = copy.deepcopy(state)

    removed = 0
    # Older terraform state format: top-level "modules" (list) with module objects containing "resources"
    if "modules" in new_state and isinstance(new_state["modules"], list):
        for mod in new_state["modules"]:
            removed += remove_matching_resources(mod)

    # Newer state format: top-level "resources"
    if "resources" in new_state and isinstance(new_state["resources"], list):
        before = len(new_state["resources"])
        new_state["resources"] = [
            r for r in new_state["resources"]
            if not (r.get("type") == "github_repository_collaborator" and r.get("name") == "repo_collaborators")
        ]
        removed += before - len(new_state["resources"])

    print(f"Total resource blocks removed: {removed}")

    # write modified file
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(new_state, f, indent=2)

    print("Wrote modified state to:", OUT)
    print("Recommendation: Inspect the modified state (e.g. search for 'repo_collaborators') and only push if it looks correct.")
    print("If OK, push with: terraform state push", OUT)
    sys.exit(0 if removed>0 else 3)

if __name__ == "__main__":
    main()
