#!/bin/bash
# Standard installer for solana-deployer-risk-skill
# Usage: ./install.sh [-y]

set -euo pipefail

NONINTERACTIVE=false
if [[ "${1:-}" == "-y" ]]; then
  NONINTERACTIVE=true
fi

SKILLS_DIR="$HOME/.claude/skills"
CLAUDE_DIR="$HOME/.claude"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Solana Deployer Risk Skill — Standard Install ==="
echo ""

if [ "$NONINTERACTIVE" = false ]; then
  read -p "Install to $SKILLS_DIR? [Y/n] " confirm
  if [[ "$confirm" =~ ^[Nn]$ ]]; then
    echo "Aborted. Use install-custom.sh for custom locations."
    exit 0
  fi
fi

mkdir -p "$SKILLS_DIR/solana-deployer-risk"
cp -r "$REPO_DIR/skill/"* "$SKILLS_DIR/solana-deployer-risk/"
cp -r "$REPO_DIR/agents" "$SKILLS_DIR/solana-deployer-risk/" 2>/dev/null || true
cp -r "$REPO_DIR/commands" "$SKILLS_DIR/solana-deployer-risk/" 2>/dev/null || true

mkdir -p "$CLAUDE_DIR"
cp "$REPO_DIR/CLAUDE.md" "$CLAUDE_DIR/CLAUDE-solana-deployer-risk.md"

echo ""
echo "✅ Installed to $SKILLS_DIR/solana-deployer-risk/"
echo "✅ Configuration copied to $CLAUDE_DIR/CLAUDE-solana-deployer-risk.md"
echo ""
echo "Note: this skill extends solana-dev-skill. If you haven't installed it:"
echo "  git clone https://github.com/solana-foundation/solana-dev-skill"
echo ""
echo "Try asking Claude: \"Help me design a deployer risk scoring system for Solana\""
