# dotfiles

Richard's Claude Code + shell config.

## What's here

| Path | Purpose |
|------|---------|
| `.claude/settings.json` | Global Claude Code settings + hooks |
| `.claude/hooks/` | Session hooks (GSD auto-resume, context monitor, etc.) |
| `.claude/skills/` | All installed skills (GSD, superpowers, custom) |
| `.claude/commands/` | Slash command definitions |
| `.zshrc` | Shell config (includes `claude --continue` alias) |

## Install on a new machine

```bash
git clone https://github.com/xenoxavier/dotfiles ~/dotfiles
cd ~/dotfiles
./install.sh
```

Then install plugins:
```bash
claude plugin marketplace add xenoxavier/context-mode
claude plugin install context-mode@context-mode
claude plugin marketplace add xenoxavier/superpowers
claude plugin install superpowers@superpowers-dev
npx get-shit-done-cc@latest
```
