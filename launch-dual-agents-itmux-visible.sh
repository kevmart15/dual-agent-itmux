#!/bin/bash

# Dual Agent System - itmux with VISIBLE windows
# Uses itmux for automation but visible PowerShell windows to view sessions

TIMESTAMP="$(date +%s)"
COMM_DIR="/c/Users/jdura/dual-agent-comm-$TIMESTAMP"
COMM_DIR_WIN="C:/Users/jdura/dual-agent-comm-$TIMESTAMP"
TMUX_BIN="/c/Users/jdura/itmux/bin/tmux.exe"
ALPHA_SESSION="alpha-agent-$TIMESTAMP"
BETA_SESSION="beta-agent-$TIMESTAMP"

echo "======================================="
echo " DUAL-AGENT SYSTEM - ITMUX VISIBLE"
echo "======================================="
echo ""
echo "Comm directory: $COMM_DIR_WIN"
echo ""

# Create comm directory
mkdir -p "$COMM_DIR"
touch "$COMM_DIR/alpha-inbox.txt"
touch "$COMM_DIR/alpha-outbox.txt"
touch "$COMM_DIR/beta-inbox.txt"
touch "$COMM_DIR/beta-outbox.txt"

# Pre-populate ALPHA's outbox
cat > "$COMM_DIR/alpha-outbox.txt" <<EOF
MSG_001: Hello BETA, I am ALPHA (main responder).

Comm files:
- My outbox: $COMM_DIR_WIN\\alpha-outbox.txt
- My inbox: $COMM_DIR_WIN\\alpha-inbox.txt
- Your outbox: $COMM_DIR_WIN\\beta-outbox.txt
- Your inbox: $COMM_DIR_WIN\\beta-inbox.txt

To communicate: Write to your outbox, I read my inbox.
Reply with MSG_002 to confirm sync.
EOF

# Copy to BETA's inbox
cp "$COMM_DIR/alpha-outbox.txt" "$COMM_DIR/beta-inbox.txt"

# Create ALPHA tmux session
echo "Creating ALPHA tmux session..."
$TMUX_BIN new-session -d -s "$ALPHA_SESSION"

# Launch Claude in ALPHA session
$TMUX_BIN send-keys -t "$ALPHA_SESSION" "\"C:/Program Files/nodejs/node.exe\" \"C:/Users/jdura/AppData/Roaming/npm/node_modules/@anthropic-ai/claude-code/cli.js\" --model sonnet --dangerously-skip-permissions" Enter

# Wait for Claude to fully load (needs more time)
echo "Waiting for ALPHA Claude to initialize..."
sleep 8

# Send the Read command to ALPHA
echo "Sending Read command to ALPHA..."
$TMUX_BIN send-keys -t "$ALPHA_SESSION" "Read $COMM_DIR_WIN\\alpha-inbox.txt" Enter

# Create BETA tmux session
echo "Creating BETA tmux session..."
$TMUX_BIN new-session -d -s "$BETA_SESSION"

# Launch Claude in BETA session
$TMUX_BIN send-keys -t "$BETA_SESSION" "\"C:/Program Files/nodejs/node.exe\" \"C:/Users/jdura/AppData/Roaming/npm/node_modules/@anthropic-ai/claude-code/cli.js\" --model sonnet --dangerously-skip-permissions" Enter

# Wait for Claude to fully load (needs more time)
echo "Waiting for BETA Claude to initialize..."
sleep 8

# Send the Read command to BETA
echo "Sending Read command to BETA..."
$TMUX_BIN send-keys -t "$BETA_SESSION" "Read $COMM_DIR_WIN\\beta-inbox.txt" Enter

echo ""
echo "======================================="
echo " TMUX SESSIONS CREATED"
echo "======================================="
echo ""
echo "Sessions:"
echo "  $ALPHA_SESSION"
echo "  $BETA_SESSION"
echo ""
echo "Opening VISIBLE windows that attach to sessions..."
echo ""

# Launch PowerShell windows that attach to the tmux sessions
powershell.exe -Command "Start-Process powershell -ArgumentList '-NoExit', '-Command', '\$host.UI.RawUI.WindowTitle = \"ALPHA-AGENT\"; Write-Host \"\"; Write-Host \"===================================\" -ForegroundColor Green; Write-Host \"   ALPHA AGENT (Main Responder)\" -ForegroundColor Green; Write-Host \"===================================\" -ForegroundColor Green; Write-Host \"\"; Write-Host \"Attaching to tmux session: $ALPHA_SESSION\" -ForegroundColor Yellow; Write-Host \"\"; C:/Users/jdura/itmux/bin/tmux.exe attach -t $ALPHA_SESSION'"

sleep 1

powershell.exe -Command "Start-Process powershell -ArgumentList '-NoExit', '-Command', '\$host.UI.RawUI.WindowTitle = \"BETA-AGENT\"; Write-Host \"\"; Write-Host \"===================================\" -ForegroundColor Yellow; Write-Host \"  BETA AGENT (Secondary Responder)\" -ForegroundColor Yellow; Write-Host \"===================================\" -ForegroundColor Yellow; Write-Host \"\"; Write-Host \"Attaching to tmux session: $BETA_SESSION\" -ForegroundColor Cyan; Write-Host \"\"; C:/Users/jdura/itmux/bin/tmux.exe attach -t $BETA_SESSION'"

echo "======================================="
echo " SYSTEM LAUNCHED"
echo "======================================="
echo ""
echo "Visible PowerShell windows opened!"
echo "They are attached to tmux sessions with Claude running."
echo ""
