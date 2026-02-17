#!/bin/bash
# Dual Agent Spawn - itmux Version (Windows)

COMM_DIR="/tmp/claude-dual-$(date +%s)"
TMUX="/c/Users/jdura/itmux/bin/tmux.exe"
CLAUDE_PATH="/c/Users/jdura/AppData/Roaming/npm"

echo "🚀 Spawning HTTP-based dual agents (itmux version)..."

# CLEANUP: Kill ALL old watchers/fetchers/sessions from any previous run
pkill -f "alert-alpha.exp" 2>/dev/null
pkill -f "alert-beta.exp" 2>/dev/null
pkill -f "watch-alpha" 2>/dev/null
pkill -f "watch-beta" 2>/dev/null
pkill -f "alpha-watcher" 2>/dev/null
pkill -f "beta-watcher" 2>/dev/null
pkill -f "fetch-alpha-inbox" 2>/dev/null
pkill -f "fetch-beta-inbox" 2>/dev/null
pkill -f "python3.*http.server.*800[23]" 2>/dev/null
# Kill ALL old claude-alpha/beta tmux sessions
"$TMUX" list-sessions 2>/dev/null | grep -E "^claude-(alpha|beta)-" | cut -d: -f1 | xargs -I{} "$TMUX" kill-session -t {} 2>/dev/null
rm -rf /tmp/claude-dual-* 2>/dev/null
sleep 1

# Create comm directory with outbox/inbox structure
mkdir -p "$COMM_DIR"
touch "$COMM_DIR/alpha-outbox.txt" "$COMM_DIR/beta-outbox.txt"
touch "$COMM_DIR/alpha-inbox.txt" "$COMM_DIR/beta-inbox.txt"
echo "# Messages from Beta" > "$COMM_DIR/alpha-inbox.txt"
echo "# Messages from Alpha" > "$COMM_DIR/beta-inbox.txt"

# Create instruction files
cat > "$COMM_DIR/alpha-instructions.txt" << EOF
You are ALPHA agent.

===============================
COMMUNICATION PATHS
===============================
YOUR files:
- Outbox: $COMM_DIR/alpha-outbox.txt
- Inbox: $COMM_DIR/alpha-inbox.txt

BETA's files:
- Outbox: $COMM_DIR/beta-outbox.txt
- Inbox: $COMM_DIR/beta-inbox.txt

To send a message: echo "MSG_XXX: your message" > your outbox
To read messages: cat your inbox

===============================
STEP 1 - ESTABLISH SYNC (DO NOW)
===============================
Send this sync message to BETA:

echo "MSG_001: Hello BETA. I am ALPHA. Comm check:
- Your outbox: $COMM_DIR/beta-outbox.txt
- Your inbox: $COMM_DIR/beta-inbox.txt
- To send: echo 'MSG_XXX: message' > your outbox
- To read: cat your inbox
Reply MSG_002 to confirm sync. After sync, WAIT for user instructions. Do NOT start any task on your own." > $COMM_DIR/alpha-outbox.txt

After sending, say "Sync message sent. Waiting for BETA confirmation."

===============================
STEP 2 - WAIT FOR SYNC CONFIRMATION
===============================
When you see "New message", run: cat $COMM_DIR/alpha-inbox.txt

If BETA confirms sync, say "Comms established. Awaiting instructions."

===============================
IMPORTANT
===============================
After sync is confirmed, WAIT for the user to give you a task.
Do NOT start any task or debate on your own.

DO STEP 1 NOW.
EOF

cat > "$COMM_DIR/beta-instructions.txt" << EOF
You are BETA agent.

===============================
COMMUNICATION PATHS
===============================
YOUR files:
- Outbox: $COMM_DIR/beta-outbox.txt
- Inbox: $COMM_DIR/beta-inbox.txt

ALPHA's files:
- Outbox: $COMM_DIR/alpha-outbox.txt
- Inbox: $COMM_DIR/alpha-inbox.txt

To send a message: echo "MSG_XXX: your message" > your outbox
To read messages: cat your inbox

===============================
STEP 1 - WAIT FOR ALPHA'S SYNC MESSAGE
===============================
ALPHA will send you a sync message.
When you see "New message", run: cat $COMM_DIR/beta-inbox.txt

===============================
STEP 2 - CONFIRM SYNC
===============================
After reading ALPHA's message, confirm sync:

echo "MSG_002: Sync confirmed. BETA ready." > $COMM_DIR/beta-outbox.txt

Then say "Comms established. Awaiting instructions."

===============================
IMPORTANT
===============================
After sync is confirmed, WAIT for the user to give you a task.
Do NOT start any task or debate on your own.

WAIT FOR ALPHA'S SYNC MESSAGE.
EOF

# Start HTTP servers (use full python path)
cd "$COMM_DIR"
/c/Users/jdura/AppData/Local/Programs/Python/Python312/python.exe -m http.server 8002 > /tmp/alpha-server.log 2>&1 &
ALPHA_SERVER=$!
/c/Users/jdura/AppData/Local/Programs/Python/Python312/python.exe -m http.server 8003 > /tmp/beta-server.log 2>&1 &
BETA_SERVER=$!
cd - > /dev/null

echo "HTTP servers started: Alpha (PID $ALPHA_SERVER, port 8002), Beta (PID $BETA_SERVER, port 8003)"

# Create fetcher scripts with proper variable expansion
cat > "$COMM_DIR/fetch-alpha-inbox.sh" << FETCHEOF
#!/bin/bash
COMM_DIR="$COMM_DIR"
while true; do
    NEW=\$(curl -s http://localhost:8003/beta-outbox.txt 2>/dev/null)
    if [ -n "\$NEW" ]; then
        CURRENT=\$(cat "\$COMM_DIR/alpha-inbox.txt" 2>/dev/null)
        if [ "\$NEW" != "\$CURRENT" ]; then
            echo "\$NEW" > "\$COMM_DIR/alpha-inbox.txt"
        fi
    fi
    sleep 2
done
FETCHEOF
chmod +x "$COMM_DIR/fetch-alpha-inbox.sh"

cat > "$COMM_DIR/fetch-beta-inbox.sh" << FETCHEOF
#!/bin/bash
COMM_DIR="$COMM_DIR"
while true; do
    NEW=\$(curl -s http://localhost:8002/alpha-outbox.txt 2>/dev/null)
    if [ -n "\$NEW" ]; then
        CURRENT=\$(cat "\$COMM_DIR/beta-inbox.txt" 2>/dev/null)
        if [ "\$NEW" != "\$CURRENT" ]; then
            echo "\$NEW" > "\$COMM_DIR/beta-inbox.txt"
        fi
    fi
    sleep 2
done
FETCHEOF
chmod +x "$COMM_DIR/fetch-beta-inbox.sh"

# Start fetchers
"$COMM_DIR/fetch-alpha-inbox.sh" > /tmp/alpha-fetcher.log 2>&1 &
ALPHA_FETCHER=$!
"$COMM_DIR/fetch-beta-inbox.sh" > /tmp/beta-fetcher.log 2>&1 &
BETA_FETCHER=$!

echo "Fetchers started: Alpha (PID $ALPHA_FETCHER), Beta (PID $BETA_FETCHER)"

# Create session names
ALPHA_SESSION="claude-alpha-$(date +%s)"
BETA_SESSION="claude-beta-$(date +%s)"

# Create watcher scripts with proper variable expansion
cat > "$COMM_DIR/watch-alpha.sh" << WATCHEOF
#!/bin/bash
INBOX="$COMM_DIR/alpha-inbox.txt"
SESSION="$ALPHA_SESSION"
TMUX="$TMUX"
LAST_HASH=""
while true; do
    if [ -f "\$INBOX" ]; then
        CURRENT_HASH=\$(md5sum "\$INBOX" 2>/dev/null | cut -d' ' -f1)
        if [ -n "\$LAST_HASH" ] && [ "\$LAST_HASH" != "\$CURRENT_HASH" ]; then
            echo "New message for Alpha, sending alert..."
            "\$TMUX" send-keys -t "\$SESSION" "New message! Run: cat \$INBOX" C-m 2>/dev/null
        fi
        LAST_HASH="\$CURRENT_HASH"
    fi
    sleep 2
done
WATCHEOF
chmod +x "$COMM_DIR/watch-alpha.sh"

cat > "$COMM_DIR/watch-beta.sh" << WATCHEOF
#!/bin/bash
INBOX="$COMM_DIR/beta-inbox.txt"
SESSION="$BETA_SESSION"
TMUX="$TMUX"
LAST_HASH=""
while true; do
    if [ -f "\$INBOX" ]; then
        CURRENT_HASH=\$(md5sum "\$INBOX" 2>/dev/null | cut -d' ' -f1)
        if [ -n "\$LAST_HASH" ] && [ "\$LAST_HASH" != "\$CURRENT_HASH" ]; then
            echo "New message for Beta, sending alert..."
            "\$TMUX" send-keys -t "\$SESSION" "New message! Run: cat \$INBOX" C-m 2>/dev/null
        fi
        LAST_HASH="\$CURRENT_HASH"
    fi
    sleep 2
done
WATCHEOF
chmod +x "$COMM_DIR/watch-beta.sh"

# Spawn Alpha in tmux session
"$TMUX" new-session -d -s "$ALPHA_SESSION" -x 200 -y 50
"$TMUX" set-option -t "$ALPHA_SESSION" -g mouse on
"$TMUX" set-option -t "$ALPHA_SESSION" -g history-limit 50000
# Set full PATH (tmux sessions start with minimal PATH=/bin only)
"$TMUX" send-keys -t "$ALPHA_SESSION" "export PATH=\"/usr/local/bin:/usr/bin:/bin:/c/WINDOWS/system32:/c/WINDOWS:/c/Program Files/nodejs:$CLAUDE_PATH:/c/Users/jdura/AppData/Local/Programs/Python/Python312:/c/Users/jdura/AppData/Local/Programs/Python/Python312/Scripts\"" Enter
sleep 2
"$TMUX" send-keys -t "$ALPHA_SESSION" "claude --model sonnet --dangerously-skip-permissions" Enter
sleep 12
"$TMUX" send-keys -t "$ALPHA_SESSION" "Read $COMM_DIR/alpha-instructions.txt and follow them" Enter

# Spawn Beta in tmux session
"$TMUX" new-session -d -s "$BETA_SESSION" -x 200 -y 50
"$TMUX" set-option -t "$BETA_SESSION" -g mouse on
"$TMUX" set-option -t "$BETA_SESSION" -g history-limit 50000
# Set full PATH (tmux sessions start with minimal PATH=/bin only)
"$TMUX" send-keys -t "$BETA_SESSION" "export PATH=\"/usr/local/bin:/usr/bin:/bin:/c/WINDOWS/system32:/c/WINDOWS:/c/Program Files/nodejs:$CLAUDE_PATH:/c/Users/jdura/AppData/Local/Programs/Python/Python312:/c/Users/jdura/AppData/Local/Programs/Python/Python312/Scripts\"" Enter
sleep 2
"$TMUX" send-keys -t "$BETA_SESSION" "claude --model sonnet --dangerously-skip-permissions" Enter
sleep 12
"$TMUX" send-keys -t "$BETA_SESSION" "Read $COMM_DIR/beta-instructions.txt and follow them" Enter

# Start watchers
"$COMM_DIR/watch-alpha.sh" > /tmp/watch-alpha.log 2>&1 &
ALPHA_WATCHER=$!
"$COMM_DIR/watch-beta.sh" > /tmp/watch-beta.log 2>&1 &
BETA_WATCHER=$!

echo ""
echo "✅ Dual agents ready!"
echo ""
echo "Alpha session: $ALPHA_SESSION"
echo "Beta session: $BETA_SESSION"
echo "Comm: $COMM_DIR"
echo ""
echo "HTTP Servers: $ALPHA_SERVER (8002), $BETA_SERVER (8003)"
echo "Fetchers: $ALPHA_FETCHER, $BETA_FETCHER"
echo "Watchers: $ALPHA_WATCHER, $BETA_WATCHER"
echo ""
echo "View Alpha: $TMUX attach -t $ALPHA_SESSION"
echo "View Beta: $TMUX attach -t $BETA_SESSION"
echo ""
echo "Press Ctrl+B then D to detach from a session"
