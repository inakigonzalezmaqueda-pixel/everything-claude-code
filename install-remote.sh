#!/usr/bin/env bash
# install-remote.sh — One-liner remote installer for everything-claude-code (ECC)
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/affaan-m/everything-claude-code/main/install-remote.sh | sh
#
# Customize with environment variables:
#   ECC_INSTALL_DIR  Where to clone ECC (default: $HOME/.ecc)
#   ECC_PROFILE      Install profile: full|minimal (default: full)
#   ECC_BRANCH       Branch/tag to install from (default: main)
#   ECC_REPO         Git URL override (default: upstream GitHub repo)
#
# Or pass flags after --:
#   curl -fsSL .../install-remote.sh | sh -s -- --profile minimal
#   curl -fsSL .../install-remote.sh | sh -s -- --dir /opt/ecc --profile full

set -euo pipefail

ECC_REPO="${ECC_REPO:-https://github.com/affaan-m/everything-claude-code.git}"
ECC_INSTALL_DIR="${ECC_INSTALL_DIR:-$HOME/.ecc}"
ECC_PROFILE="${ECC_PROFILE:-full}"
ECC_BRANCH="${ECC_BRANCH:-main}"

# Parse flags passed via `sh -s -- <flags>`
while [ "$#" -gt 0 ]; do
    case "$1" in
        --profile) ECC_PROFILE="$2"; shift 2 ;;
        --dir)     ECC_INSTALL_DIR="$2"; shift 2 ;;
        --branch)  ECC_BRANCH="$2"; shift 2 ;;
        --) shift; break ;;
        *) break ;;
    esac
done

# Terminal colours (suppressed when not a TTY)
if [ -t 1 ]; then
    GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
else
    GREEN=''; YELLOW=''; RED=''; NC=''
fi

say()  { printf "${GREEN}[ECC]${NC} %s\n" "$*"; }
warn() { printf "${YELLOW}[ECC] WARNING:${NC} %s\n" "$*" >&2; }
err()  { printf "${RED}[ECC] ERROR:${NC} %s\n" "$*" >&2; exit 1; }

say "everything-claude-code remote installer"
say "Profile : $ECC_PROFILE"
say "Target  : $ECC_INSTALL_DIR"
say "Branch  : $ECC_BRANCH"
echo

# ── Prerequisites ────────────────────────────────────────────────────────────

command -v git  >/dev/null 2>&1 || err "git is required. Install it from https://git-scm.com/ and retry."
command -v node >/dev/null 2>&1 || err "Node.js >=18 is required. Install it from https://nodejs.org/ and retry."
command -v npm  >/dev/null 2>&1 || err "npm is required (comes with Node.js). Install Node.js from https://nodejs.org/ and retry."

NODE_MAJOR=$(node --version | sed 's/v//' | cut -d. -f1)
[ "$NODE_MAJOR" -ge 18 ] || err "Node.js >=18 is required (found $(node --version)). Upgrade at https://nodejs.org/ and retry."

# ── Clone / update ───────────────────────────────────────────────────────────

if [ -d "$ECC_INSTALL_DIR/.git" ]; then
    say "Updating existing installation at $ECC_INSTALL_DIR ..."
    git -C "$ECC_INSTALL_DIR" fetch --depth 1 origin "$ECC_BRANCH"
    git -C "$ECC_INSTALL_DIR" checkout "$ECC_BRANCH"
    git -C "$ECC_INSTALL_DIR" reset --hard "origin/$ECC_BRANCH"
else
    say "Cloning ECC to $ECC_INSTALL_DIR ..."
    git clone --depth 1 --branch "$ECC_BRANCH" "$ECC_REPO" "$ECC_INSTALL_DIR"
fi

# ── Node dependencies ─────────────────────────────────────────────────────────

say "Installing Node.js dependencies ..."
(cd "$ECC_INSTALL_DIR" && npm install --no-audit --no-fund --loglevel=error)

# ── Apply install plan ────────────────────────────────────────────────────────

say "Applying ECC (profile: $ECC_PROFILE) ..."
(cd "$ECC_INSTALL_DIR" && node scripts/install-apply.js --profile "$ECC_PROFILE" "$@")

echo
say "Installation complete."
say "Restart Claude Code (or reload the window) to activate rules, skills, and agents."
say "To update ECC later, re-run this script or run: cd $ECC_INSTALL_DIR && git pull && ./install.sh --profile $ECC_PROFILE"
