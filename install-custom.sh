#!/bin/bash
# Custom installer for solana-deployer-risk-skill
# Usage: ./install-custom.sh

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Solana Deployer Risk Skill — Custom Install ==="
echo ""

# Location choice
echo "Where should the skill be installed?"
echo "  1) Personal  (~/.claude/skills/)"
echo "  2) Project   (./.claude/skills/)"
echo "  3) Custom path"
read -p "Choice [1-3]: " loc_choice

case "$loc_choice" in
  1) TARGET_DIR="$HOME/.claude/skills/solana-deployer-risk" ;;
  2) TARGET_DIR="./.claude/skills/solana-deployer-risk" ;;
  3) read -p "Enter custom path: " custom_path
     TARGET_DIR="$custom_path/solana-deployer-risk" ;;
  *) echo "Invalid choice."; exit 1 ;;
esac

mkdir -p "$TARGET_DIR"
cp -r "$REPO_DIR/skill/"* "$TARGET_DIR/"
cp -r "$REPO_DIR/agents" "$TARGET_DIR/" 2>/dev/null || true
cp -r "$REPO_DIR/commands" "$TARGET_DIR/" 2>/dev/null || true

echo ""
echo "✅ Skill files installed to $TARGET_DIR"
echo ""

# Check for existing solana-dev-skill
if [ -d "$HOME/.claude/skills/solana-dev" ] || [ -d "./.claude/skills/solana-dev" ]; then
  echo "ℹ️  Detected existing solana-dev-skill installation — not reinstalling core."
else
  echo "⚠️  solana-dev-skill (required core dependency) not detected."
  read -p "Install it now? [Y/n] " install_core
  if [[ ! "$install_core" =~ ^[Nn]$ ]]; then
    git clone https://github.com/solana-foundation/solana-dev-skill /tmp/solana-dev-skill
    echo "Cloned to /tmp/solana-dev-skill — follow its README to install."
  fi
fi

echo ""
echo "Where should CLAUDE.md configuration go?"
echo "  1) ~/.claude/CLAUDE.md (append)"
echo "  2) Project root ./CLAUDE.md (append)"
echo "  3) Skip"
read -p "Choice [1-3]: " claude_choice

case "$claude_choice" in
  1) cat "$REPO_DIR/CLAUDE.md" >> "$HOME/.claude/CLAUDE.md" 2>/dev/null || cp "$REPO_DIR/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
     echo "✅ Appended to ~/.claude/CLAUDE.md" ;;
  2) cat "$REPO_DIR/CLAUDE.md" >> "./CLAUDE.md" 2>/dev/null || cp "$REPO_DIR/CLAUDE.md" "./CLAUDE.md"
     echo "✅ Appended to ./CLAUDE.md" ;;
  3) echo "Skipped CLAUDE.md setup." ;;
  *) echo "Invalid choice, skipping." ;;
esac

echo ""
echo "=== Done ==="
echo "Try asking Claude: \"Help me design a deployer risk scoring system for Solana\""
