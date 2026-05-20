#!/usr/bin/env bash
set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Installing dotfiles from $DOTFILES_DIR..."

# Claude config
mkdir -p ~/.claude
cp -r "$DOTFILES_DIR/.claude/hooks" ~/.claude/
cp -r "$DOTFILES_DIR/.claude/skills" ~/.claude/
cp -r "$DOTFILES_DIR/.claude/commands" ~/.claude/
cp "$DOTFILES_DIR/.claude/settings.json" ~/.claude/settings.json

# Make hooks executable
chmod +x ~/.claude/hooks/*.sh 2>/dev/null || true

# Shell config
if [ -f "$DOTFILES_DIR/.zshrc" ]; then
  if ! grep -q "alias claude=" ~/.zshrc 2>/dev/null; then
    echo "" >> ~/.zshrc
    echo "# Claude Code — always continue last session" >> ~/.zshrc
    echo 'alias claude="claude --continue"' >> ~/.zshrc
    echo "✓ Added claude alias to ~/.zshrc"
  else
    echo "↩ claude alias already in ~/.zshrc, skipping"
  fi
fi

echo ""
echo "✓ Done! Restart your terminal and Claude Code."
