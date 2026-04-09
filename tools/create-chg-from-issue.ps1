<#
Create or update a CHG YAML file from a GitHub issue.

Usage:
  .\tools\create-chg-from-issue.ps1 -IssueNumber 1 -Repo popforge/pop-salon

Requirements:
- `gh` CLI authenticated (recommended) OR
- `GITHUB_TOKEN` environment variable set with repo access

Behavior:
- Generates a new CHG id `CHG-YYYYMMDD-NN` (NN auto-incremented) and writes
  `design-artifacts/changes/CHG-...-iss<issue>.yaml` unless `-OutFile` provided.
- If target file exists it will be overwritten.
#>

param(
    [Parameter(Mandatory=$true)][int]$IssueNumber,
    [string]$Repo = "popforge/pop-salon",
    [string]$OutFile
)

function Get-IssueFromGh {
    param($num, $repo)
    try {
        $json = gh issue view $num --repo $repo --json number,title,body,url 2>$null
        if ($LASTEXITCODE -ne 0 -or -not $json) { return $null }
        return $json | ConvertFrom-Json
    } catch { return $null }
}

function Get-IssueFromApi {
    param($num, $repo)
    $token = $env:GITHUB_TOKEN
    if (-not $token) { return $null }
    $parts = $repo -split '/'
    if ($parts.Count -ne 2) { return $null }
    $owner = $parts[0]; $name = $parts[1]
    $url = "https://api.github.com/repos/$owner/$name/issues/$num"
    $hdr = @{ Authorization = "token $token"; 'User-Agent' = 'chg-script' }
    try {
        $resp = Invoke-RestMethod -Uri $url -Headers $hdr -Method Get
        return $resp
    } catch { return $null }
}

Write-Host "Fetching issue #$IssueNumber from $Repo..."
$issue = Get-IssueFromGh -num $IssueNumber -repo $Repo
if (-not $issue) { $issue = Get-IssueFromApi -num $IssueNumber -repo $Repo }
if (-not $issue) {
    Write-Host "Failed to retrieve issue. Ensure gh is logged in or GITHUB_TOKEN is set." -ForegroundColor Red
    exit 1
}

$today = (Get-Date).ToString('yyyyMMdd')
$existing = Get-ChildItem -Path design-artifacts/changes -Filter "CHG-$today*.yaml" -File -ErrorAction SilentlyContinue
$count = 0
if ($existing) { $count = ($existing | Measure-Object).Count }
$nn = $count + 1
$id = "CHG-$today-{0:00}" -f $nn

if (-not $OutFile) {
    $OutFile = Join-Path "design-artifacts/changes" ("$id-iss$($IssueNumber).yaml")
}

$title = $issue.title -replace '"','\"'
$body = $issue.body -replace "`r`n","`n"
$bodyYaml = $body -replace "`n", "`n  "

# Attempt to get author info from git
$gitName = (git config user.name) 2>$null
$gitEmail = (git config user.email) 2>$null
if ($gitName -and $gitEmail) { $author = "$gitName <$gitEmail>" } else { $author = "" }

$ticket = if ($issue.url) { $issue.url } else { "https://github.com/$Repo/issues/$IssueNumber" }

$yaml = @"
id: $id
title: "$title"
summary: |
  $bodyYaml
author: $author
date: $(Get-Date -Format yyyy-MM-dd)
scope:
  - 
pr: ""
commit: ""
ticket: "$ticket"
dependencies: []
status: draft
migration_notes: |
  - 
tests_updated: false
"@

Set-Content -Path $OutFile -Value $yaml -Encoding UTF8
Write-Host "Wrote CHG file: $OutFile" -ForegroundColor Green
