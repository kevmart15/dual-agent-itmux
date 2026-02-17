# Dual-Agent System with iTMux

A system for running two Claude Code instances simultaneously that can communicate with each other through shared file-based message passing.

## 🤖 Overview

This dual-agent system uses iTMux (tmux for Windows) to manage two separate Claude Code sessions (ALPHA and BETA) that can communicate asynchronously through shared text files. Each agent reads from their inbox and writes to their outbox, enabling collaborative AI workflows.

## ✨ Features

- **Dual Claude Instances**: Run two Claude Code agents simultaneously
- **File-Based Communication**: Agents communicate through shared inbox/outbox files
- **Visible Windows**: Each agent runs in its own PowerShell window for monitoring
- **Tmux Session Management**: Uses iTMux for robust session handling
- **Asynchronous Messaging**: Agents can work independently and sync when needed
- **Timestamped Sessions**: Each run creates unique communication directories

## 🏗️ Architecture

```
┌─────────────┐                    ┌─────────────┐
│   ALPHA     │                    │    BETA     │
│   Agent     │                    │   Agent     │
│ (Main)      │                    │ (Secondary) │
└──────┬──────┘                    └──────┬──────┘
       │                                  │
       │ Writes                    Writes │
       ▼                                  ▼
┌──────────────┐              ┌──────────────┐
│ alpha-outbox │              │ beta-outbox  │
└──────┬───────┘              └──────┬───────┘
       │                              │
       │ Copies to                    │ Copies to
       ▼                              ▼
┌──────────────┐              ┌──────────────┐
│ beta-inbox   │              │ alpha-inbox  │
└──────┬───────┘              └──────┬───────┘
       │                              │
       │ Reads                  Reads │
       ▼                              ▼
   ┌─────────────┐            ┌─────────────┐
   │    BETA     │            │   ALPHA     │
   └─────────────┘            └─────────────┘
```

## 📋 Prerequisites

- **Windows OS**: Designed for Windows (Git Bash/MSYS2)
- **Node.js**: Required for Claude Code CLI
- **Claude Code CLI**: Installed via npm
- **iTMux**: Tmux compiled for Windows (included in itmux directory)

## 🚀 Installation

1. **Clone the repository**:
```bash
git clone https://github.com/kevmart15/dual-agent-itmux.git
cd dual-agent-itmux
```

2. **Ensure iTMux is available**:
   - The scripts expect iTMux at `C:/Users/[USER]/itmux/bin/tmux.exe`
   - Adjust paths in scripts if your iTMux is elsewhere

3. **Verify Claude Code CLI**:
```bash
node "C:/Users/[USER]/AppData/Roaming/npm/node_modules/@anthropic-ai/claude-code/cli.js" --version
```

## 🎮 Usage

### Launch Dual-Agent System

**With Visible Windows** (Recommended):
```bash
./launch-dual-agents-itmux-visible.sh
```

This will:
1. Create a timestamped communication directory
2. Initialize inbox/outbox files for both agents
3. Launch two tmux sessions (alpha-agent and beta-agent)
4. Start Claude Code in each session
5. Open two PowerShell windows showing each agent

**With Spawn Script** (Alternative):
```bash
./spawn-dual-agents-fixed.sh
```

### Communication Files

Each run creates a directory: `C:/Users/[USER]/dual-agent-comm-[TIMESTAMP]/`

**Files**:
- `alpha-inbox.txt` - Messages for ALPHA to read
- `alpha-outbox.txt` - Messages ALPHA writes
- `beta-inbox.txt` - Messages for BETA to read
- `beta-outbox.txt` - Messages BETA writes

### Message Format

Agents use a simple message protocol:

```
MSG_001: [Your message here]

Additional details can go here.
Multiple lines supported.
```

### Example Workflow

1. **ALPHA** writes to `alpha-outbox.txt`:
```
MSG_001: Hello BETA, please analyze this data: [data]
```

2. **Copy to BETA's inbox**:
```bash
cp alpha-outbox.txt beta-inbox.txt
```

3. **BETA** reads `beta-inbox.txt` and writes to `beta-outbox.txt`:
```
MSG_002: Analysis complete. Results: [results]
```

4. **Copy to ALPHA's inbox**:
```bash
cp beta-outbox.txt alpha-inbox.txt
```

5. **ALPHA** reads the response from `alpha-inbox.txt`

## 🔧 Configuration

### Modify Paths

Edit the scripts to change:

```bash
# Communication directory location
COMM_DIR="/c/Users/jdura/dual-agent-comm-$TIMESTAMP"

# iTMux binary location
TMUX_BIN="/c/Users/jdura/itmux/bin/tmux.exe"

# Claude Code CLI path
"C:/Program Files/nodejs/node.exe" "C:/Users/jdura/AppData/Roaming/npm/node_modules/@anthropic-ai/claude-code/cli.js"
```

### Adjust Timing

```bash
# Wait time for Claude to initialize (seconds)
sleep 8  # Increase if Claude doesn't load in time
```

## 💡 Use Cases

1. **Collaborative Problem Solving**: One agent researches while another implements
2. **Code Review**: One agent writes code, another reviews it
3. **Parallel Processing**: Split large tasks between agents
4. **Agent Specialization**: Configure each agent for different tasks
5. **Error Checking**: One agent validates another's output
6. **Research & Development**: One agent explores, another documents

## 📊 Session Management

### List Running Sessions
```bash
C:/Users/[USER]/itmux/bin/tmux.exe list-sessions
```

### Attach to a Session
```bash
C:/Users/[USER]/itmux/bin/tmux.exe attach -t alpha-agent-[TIMESTAMP]
```

### Kill a Session
```bash
C:/Users/[USER]/itmux/bin/tmux.exe kill-session -t alpha-agent-[TIMESTAMP]
```

### Kill All Sessions
```bash
C:/Users/[USER]/itmux/bin/tmux.exe kill-server
```

## 🐛 Troubleshooting

### Sessions Don't Start
- Check iTMux is installed at expected path
- Verify Claude Code CLI path is correct
- Increase sleep time in scripts

### Agents Don't Communicate
- Ensure inbox/outbox files have correct permissions
- Check file paths use Windows format (C:/)
- Verify files are being copied between inbox/outbox

### PowerShell Windows Don't Open
- Run script from Git Bash or MSYS2
- Check PowerShell execution policy
- Try running as administrator

## 📝 Script Details

### `launch-dual-agents-itmux-visible.sh`

Main launcher that:
- Creates communication directory with unique timestamp
- Initializes all inbox/outbox files
- Pre-populates ALPHA's outbox with initial message
- Creates two tmux sessions
- Launches Claude in each session
- Opens visible PowerShell windows attached to sessions

### `spawn-dual-agents-fixed.sh`

Alternative launcher with similar functionality but different window management approach.

## ⚠️ Important Notes

- **Unique Sessions**: Each launch creates new sessions with timestamps to avoid conflicts
- **Manual Coordination**: Currently requires manual copying between inboxes/outboxes
- **Resource Usage**: Running two Claude instances is resource-intensive
- **Session Cleanup**: Remember to kill sessions when done to free resources

## 🔒 Security

- Runs with `--dangerously-skip-permissions` flag for automation
- Communication files are local and not encrypted
- Be mindful of what data is shared between agents

## 🤝 Contributing

Improvements welcome! Potential enhancements:

- Automatic inbox/outbox syncing with file watchers
- Web UI for monitoring both agents
- Message queue system
- Agent orchestration layer
- Logging and session replay

## 📜 License

Open source - use and modify as needed.

## 🙏 Credits

- Uses iTMux (tmux port for Windows)
- Built for Anthropic's Claude Code CLI
- Created for advanced AI agent workflows

---

**Run two minds better than one.** 🤖🤖
