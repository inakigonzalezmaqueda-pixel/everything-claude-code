#!/usr/bin/env pwsh
# install-remote.ps1 — One-liner remote installer for everything-claude-code (ECC)
#
# Usage (PowerShell):
#   iwr https://raw.githubusercontent.com/affaan-m/everything-claude-code/main/install-remote.ps1 | iex
#
# Customize with environment variables or parameters:
#   $env:ECC_INSTALL_DIR = 'C:\Users\you\.ecc'
#   $env:ECC_PROFILE     = 'minimal'
#   $env:ECC_BRANCH      = 'main'

[CmdletBinding()]
param(
    [string]$Profile    = $env:ECC_PROFILE     ?? 'full',
    [string]$Dir        = $env:ECC_INSTALL_DIR ?? (Join-Path $HOME '.ecc'),
    [string]$Branch     = $env:ECC_BRANCH      ?? 'main',
    [string]$Repo       = $env:ECC_REPO        ?? 'https://github.com/affaan-m/everything-claude-code.git'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Say  { param([string]$Msg) Write-Host "[ECC] $Msg" -ForegroundColor Green }
function Warn { param([string]$Msg) Write-Warning "[ECC] $Msg" }
function Err  { param([string]$Msg) Write-Error "[ECC] ERROR: $Msg"; exit 1 }

Say "everything-claude-code remote installer"
Say "Profile : $Profile"
Say "Target  : $Dir"
Say "Branch  : $Branch"
Write-Host ""

# ── Prerequisites ─────────────────────────────────────────────────────────────

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Err "git is required. Install it from https://git-scm.com/ and retry."
}
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Err "Node.js >=18 is required. Install it from https://nodejs.org/ and retry."
}
if (-not (Get-Command npm -ErrorAction SilentlyContinue)) {
    Err "npm is required (comes with Node.js). Install Node.js from https://nodejs.org/ and retry."
}

$nodeVersion = (node --version).TrimStart('v')
$nodeMajor   = [int]($nodeVersion -split '\.')[0]
if ($nodeMajor -lt 18) {
    Err "Node.js >=18 is required (found v$nodeVersion). Upgrade at https://nodejs.org/ and retry."
}

# ── Clone / update ────────────────────────────────────────────────────────────

if (Test-Path (Join-Path $Dir '.git')) {
    Say "Updating existing installation at $Dir ..."
    & git -C $Dir fetch --depth 1 origin $Branch
    & git -C $Dir checkout $Branch
    & git -C $Dir reset --hard "origin/$Branch"
    if ($LASTEXITCODE -ne 0) { Err "git update failed." }
} else {
    Say "Cloning ECC to $Dir ..."
    & git clone --depth 1 --branch $Branch $Repo $Dir
    if ($LASTEXITCODE -ne 0) { Err "git clone failed." }
}

# ── Node dependencies ─────────────────────────────────────────────────────────

Say "Installing Node.js dependencies ..."
Push-Location $Dir
try {
    & npm install --no-audit --no-fund --loglevel=error
    if ($LASTEXITCODE -ne 0) { Err "npm install failed." }
} finally { Pop-Location }

# ── Apply install plan ────────────────────────────────────────────────────────

Say "Applying ECC (profile: $Profile) ..."
Push-Location $Dir
try {
    & node scripts/install-apply.js --profile $Profile
    if ($LASTEXITCODE -ne 0) { Err "Install failed." }
} finally { Pop-Location }

Write-Host ""
Say "Installation complete."
Say "Restart Claude Code (or reload the window) to activate rules, skills, and agents."
Say "To update ECC later: cd $Dir; git pull; .\install.ps1 --profile $Profile"
