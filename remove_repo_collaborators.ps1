<#
remove_repo_collaborators.ps1
PowerShell-only: remove all github_repository_collaborator.repo_collaborators[...] entries
Usage: Open PowerShell in your terraform working dir and run:
    .\remove_repo_collaborators.ps1
#>

set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# --- timestamped backups dir
$ts = (Get-Date).ToString('yyyyMMdd-HHmmss')
$backupsDir = Join-Path -Path (Get-Location) -ChildPath "backups"
if (-not (Test-Path $backupsDir)) { New-Item -Path $backupsDir -ItemType Directory | Out-Null }

Write-Host "Backing up current state..."

# pull current state into a file (works with local and remote backends)
$stateFile = Join-Path (Get-Location) "state.tfstate"
terraform state pull | Out-File -FilePath $stateFile -Encoding utf8

# copy to timestamped backup
$backupPulled = Join-Path $backupsDir "state.$ts.tfstate"
Copy-Item -Path $stateFile -Destination $backupPulled -Force
Write-Host "Saved snapshot to: $backupPulled"

# also back up local terraform.tfstate if present
$localTfstate = Join-Path (Get-Location) ".terraform\terraform.tfstate"
if (Test-Path $localTfstate) {
    $localBackup = Join-Path $backupsDir "terraform.tfstate.$ts.bak"
    Copy-Item -Path $localTfstate -Destination $localBackup -Force
    Write-Host "Backed up local .terraform/terraform.tfstate to: $localBackup"
}

# read JSON
Write-Host "Loading state JSON..."
$raw = Get-Content -Raw -Path $stateFile -Encoding UTF8
if ([string]::IsNullOrWhiteSpace($raw)) {
    Write-Error "Pulled state file is empty. Aborting."
    exit 2
}

$state = $raw | ConvertFrom-Json -Depth 100

# helper: counts and removal
function Count-Matching($obj) {
    $count = 0
    if ($null -eq $obj) { return 0 }
    if ($obj.PSObject.Properties.Match('resources')) {
        $res = $obj.resources
        if ($res -ne $null) {
            foreach ($r in $res) {
                if ($r.type -eq 'github_repository_collaborator' -and $r.name -eq 'repo_collaborators') { $count += 1 }
            }
        }
    }
    # modules (newer states may also have top-level resources; recurse child_modules & modules)
    if ($obj.PSObject.Properties.Match('modules')) {
        foreach ($m in $obj.modules) { $count += Count-Matching $m }
    }
    if ($obj.PSObject.Properties.Match('child_modules')) {
        foreach ($cm in $obj.child_modules) { $count += Count-Matching $cm }
    }
    return $count
}

function Remove-Matching([ref]$obj) {
    $removed = 0
    if ($null -eq $obj.Value) { return 0 }
    # remove from top-level resources array if present
    if ($obj.Value.PSObject.Properties.Match('resources')) {
        $res = @()
        $before = 0
        if ($obj.Value.resources -ne $null) {
            $before = $obj.Value.resources.Count
            foreach ($r in $obj.Value.resources) {
                if ($r.type -eq 'github_repository_collaborator' -and $r.name -eq 'repo_collaborators') {
                    $removed += 1
                } else {
                    $res += $r
                }
            }
        }
        # reassign resources (ensure null vs empty array behavior remains reasonable)
        if ($res.Count -gt 0) {
            $obj.Value.resources = $res
        } else {
            # remove the property to keep JSON tidy
            $obj.Value.PSObject.Properties.Remove('resources') | Out-Null
        }
    }

    # recurse into modules
    if ($obj.Value.PSObject.Properties.Match('modules')) {
        foreach ($m in $obj.Value.modules) {
            $r = Remove-Matching ([ref]$m)
            $removed += $r
        }
    }
    # recurse into child_modules (older terraform states)
    if ($obj.Value.PSObject.Properties.Match('child_modules')) {
        foreach ($cm in $obj.Value.child_modules) {
            $r = Remove-Matching ([ref]$cm)
            $removed += $r
        }
    }
    return $removed
}

# Count before
$beforeCount = Count-Matching $state
Write-Host "Found $beforeCount matching resource block(s) in state (github_repository_collaborator repo_collaborators)."

if ($beforeCount -eq 0) {
    Write-Host "Nothing to remove. Exiting."
    exit 0
}

# Remove matching blocks
$removedTotal = Remove-Matching ([ref]$state)
Write-Host "Removed $removedTotal resource block(s) from state structure."

# Also handle top-level 'resources' array (some state versions store all resources here)
if ($state.PSObject.Properties.Match('resources')) {
    $beforeTop = 0
    if ($state.resources -ne $null) { $beforeTop = $state.resources.Count }
    $newTop = @()
    foreach ($r in $state.resources) {
        if ($r.type -eq 'github_repository_collaborator' -and $r.name -eq 'repo_collaborators') {
            $removedTotal += 1
        } else {
            $newTop += $r
        }
    }
    if ($newTop.Count -gt 0) {
        $state.resources = $newTop
    } else {
        $state.PSObject.Properties.Remove('resources') | Out-Null
    }
}

Write-Host "Total removed (including top-level resources): $removedTotal"

# write modified state
$modifiedFile = Join-Path (Get-Location) "state.tfstate.modified"
# ConvertTo-Json can truncate nested objects unless depth is high enough; we set 100
$state | ConvertTo-Json -Depth 100 | Out-File -FilePath $modifiedFile -Encoding utf8

Write-Host "Wrote modified state to: $modifiedFile"

# Quick check: search for any remaining occurrences of repo_collaborators
$remaining = Select-String -Path $modifiedFile -Pattern 'repo_collaborators' -SimpleMatch -AllMatches
if ($remaining.Count -eq 0) {
    Write-Host "No occurrences of 'repo_collaborators' remain in the modified state file."
} else {
    Write-Warning "Found $($remaining.Count) textual occurrences of 'repo_collaborators' in modified file. Inspect manually before pushing."
}

Write-Host ""
Write-Host "NEXT STEPS (choose one):"
Write-Host "1) Inspect the modified file:"
Write-Host "   notepad $modifiedFile   # or use your preferred editor"
Write-Host "2) If it looks good, push it to the backend (this overwrites state):"
Write-Host "   terraform state push $modifiedFile"
Write-Host "3) If you want me to run the push command for you, run this script again with the -Push flag (not implemented automatically for safety)."
Write-Host ""
Write-Host "To restore original pulled snapshot if needed:"
Write-Host "   copy `"$backupPulled`" `".\state.tfstate.restore.bak`""
Write-Host ""
Write-Host "Script finished."
