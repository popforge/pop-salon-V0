<#
.NAME
    start-change.ps1 - Automate branch creation and CHG generation from an issue

.SYNOPSIS
    .\scripts\start-change.ps1 -IssueNumber 1 [-Repo "owner/repo"] [-BranchName "myprefix"] [-UseIssueTitle]

.DESCRIPTION
    1) Installs git hooks if missing (calls .\scripts\install-githooks.ps1).
    2) Creates and checks out a branch (either provided or derived from the issue title when possible).
    3) Calls .\tools\create-chg-from-issue.ps1 to generate the CHG file in the new branch.

.NOTES
    - If `-UseIssueTitle` is specified the script will try to read the issue title from GitHub using
      the GITHUB_TOKEN environment variable (a personal access token with `repo` scope).
    - If GitHub access is not available it falls back to `chg/iss-<number>` branch name.
#>

param(
    [Parameter(Mandatory=$true)] [int]$IssueNumber,
    [string]$Repo = "popforge/pop-salon",
    [string]$BranchName = "",
    [switch]$UseIssueTitle
)

function Write-Info($m) { Write-Host "[info] $m" }
function Write-ErrorAndExit($m) { Write-Host "[error] $m" -ForegroundColor Red; exit 1 }

# ensure we're inside a git repo
if (-not (Test-Path .git)) { Write-ErrorAndExit "Current folder is not a git repository (no .git directory found)." }

# install hooks if missing
$precommit = Join-Path .git "hooks\pre-commit"
if (-not (Test-Path $precommit)) {
    Write-Info "Git hooks not detected — installing via .\scripts\install-githooks.ps1"
    if (-not (Test-Path "./scripts/install-githooks.ps1")) { Write-ErrorAndExit "install-githooks.ps1 not found in ./scripts/" }
    & .\scripts\install-githooks.ps1
}

# Determine branch name
if (-not $BranchName) {
    if ($UseIssueTitle) {
        $token = $env:GITHUB_TOKEN
        if (-not $token) {
            Write-Info "GITHUB_TOKEN not set; falling back to default branch name"
            $BranchName = "chg/iss-$IssueNumber"
        }
        else {
            try {
                $uri = "https://api.github.com/repos/$Repo/issues/$IssueNumber"
                $headers = @{ Authorization = "token $token"; 'User-Agent' = 'start-change-script' }
                $issue = Invoke-RestMethod -Uri $uri -Headers $headers -ErrorAction Stop
                $title = $issue.title
                $safe = $title.ToLower() -replace '[^a-z0-9]+','-'
                $safe = $safe.Trim('-')
                if ($safe.Length -gt 50) { $safe = $safe.Substring(0,50).Trim('-') }
                if (-not $safe) { $safe = "iss-$IssueNumber" }
                $BranchName = "chg/$safe-iss$IssueNumber"
            }
            catch {
                Write-Info "Could not fetch issue title from GitHub: $_. Falling back to default branch name."
                $BranchName = "chg/iss-$IssueNumber"
            }
        }
    }
    else {
        $BranchName = "chg/iss-$IssueNumber"
    }
}

Write-Info "Creating and switching to branch: $BranchName"
git checkout -b $BranchName
if ($LASTEXITCODE -ne 0) { Write-ErrorAndExit "git checkout failed. Aborting." }

Write-Info "Calling create-chg-from-issue.ps1 for issue #$IssueNumber"
if (-not (Test-Path "./tools/create-chg-from-issue.ps1")) { Write-ErrorAndExit "tools/create-chg-from-issue.ps1 not found." }
& .\tools\create-chg-from-issue.ps1 -IssueNumber $IssueNumber -Repo $Repo

Write-Info "Searching for generated CHG file in design-artifacts/changes"
$created = Get-ChildItem -Path "design-artifacts/changes" -Filter "*iss$IssueNumber*.yaml" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if ($created) { Write-Host "CHG created: $($created.FullName)" } else { Write-Host "CHG file not found automatically — check output from create-chg-from-issue.ps1" }

Write-Info "Done. Branch '$BranchName' contains the CHG metadata (if created). Commit + push as usual."
