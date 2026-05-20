

# Added by Windsurf
export PATH="/Users/richard/.codeium/windsurf/bin:$PATH"

# OpenClaw Completion
source "/Users/richard/.openclaw/completions/openclaw.zsh"

# opencli completion
fpath=(/Users/richard/.zsh/completions $fpath)
autoload -Uz compinit && compinit

# Hermes Agent shortcut

# Hermes Agent — ensure ~/.local/bin is on PATH
export PATH="$HOME/.local/bin:$PATH"
alias nightwatch="pkill -f \"node.*server.cjs\" 2>/dev/null; sleep 1; cd /Users/richard/clawd/crypto-dashboard/crypto-dashboard && nohup node server.cjs > /tmp/server.log 2>&1 & sleep 2 && echo \"✅ Nightwatch running → http://localhost:8790\" && open http://localhost:8790"

# Auto-continue Claude sessions for context persistence
alias claude="claude --continue"
