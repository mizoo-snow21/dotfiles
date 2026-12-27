# Dotfiles

Personal dotfiles for macOS development environment.

## What's Included

- **`.zshrc`** - Zsh configuration with Homebrew and mise integration
- **`.zprofile`** - Zsh profile with Homebrew environment and PATH setup
- **`.zshenv`** - Environment variables for every zsh (interactive or not)
- **`.config/mise`** - mise (development environment manager) configuration
- **`.config/ghostty`** - Terminal configuration
- **`.config/rtk`** - rtk (token-compression proxy) configuration
- **`.config/opencode`** - opencode configuration and its rtk plugin (v2 plugin API). Orca writes its own status plugin into `plugins/`, and git ignores that plugin
- **`.claude`** - Claude Code settings, skills, agents and hooks
- **`.agents`** - Agent skills installed by the `skills` CLI, with their lockfile
- **`.codex`** - Codex CLI `config.toml`, `AGENTS.md` and `rules/` (linked per file; `auth.json`, sessions and `hooks.json`, which Orca generates, stay local)
- **`.pi`** - pi coding agent, set up separately from Claude Code: pi-pstack decides how work proceeds, so pi does not read `.claude/CLAUDE.md`. `agent/AGENTS.md` holds only the rules that apply regardless of that process, `agent/skills/` holds pi's own skills (`~/.agents/skills` is excluded in `settings.json` because it shadows pstack skills), and `agent/pstack/models.json` holds the pstack role-to-model settings (written through the link by `/setup-pstack` and `pstack_config`), `agent/web-search.json` holds the pi-web-access settings (no API keys; pass them by environment variable), `extensions/claude-hooks.ts` runs the Claude Code PreToolUse / PostToolUse hooks with the same scripts (not for foreground child agents). Local and untracked: `agents/` (pi-pstack ships its agent definitions; an existing local `agents/` is left as is), `mcp.json` (copied from `~/.claude.json` by `scripts/setup-claude-code-mcp.sh`), `settings.json` (pi writes a per-install `deviceId` into it), `extensions/rtk.ts` (`rtk init -g --agent pi`), `auth.json`, sessions, `trust.json` and the installer's `install/` and `bin/`. Packages (pi-pstack from the fork's `main`, ponytail, pi-lens, pi-web-access, pi-agent-browser, pi-tidy, context7-pi, pi-cache-optimizer, pi-cached-compaction) are installed by the pi section of `install.sh`; pi-lens reads `.pi-lens/config.json` (linked to `~/.pi-lens/config.json`): pyright is off for Python; ty runs as the Python language server for type diagnostics (the project's `.venv/bin/ty` when the project pins it, otherwise the one installed by mise; pi-lens resolves ruff the same way), ruff still lints and auto-formats, and jedi keeps go-to-definition. Python formatting can still happen twice (pi-lens and the Claude python-quality hook). Not reproduced by `install.sh`, by hand after a fresh install: `pi` → `/login openai` (or `anthropic`) and `/model` for the default model (`settings.json` is untracked), and `pi mcp login mfc_ca` for the MCP OAuth
- **`.cursor`** - Cursor IDE configuration (settings, extensions, commands)
- **`Brewfile`** - Homebrew packages and casks management
- **`install.sh`** - Automated installation script
- **`update.sh`** - Easy update script for keeping dotfiles in sync

## Installation

### Quick Setup (New Machine)

```bash
git clone https://github.com/mizoo-snow21/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

`install.sh` first installs Homebrew and the `Brewfile` packages, then links the shell dotfiles and installs tools from mise. This avoids first-run errors on a fresh Mac before `brew` or `mise` exist.

### Manual Installation

1. Clone this repository:
   ```bash
   git clone https://github.com/mizoo-snow21/dotfiles.git ~/dotfiles
   ```

2. Run the installation script:
   ```bash
   cd ~/dotfiles
   chmod +x install.sh
   ./install.sh
   ```

3. Restart your shell or run:
   ```bash
   source ~/.zprofile
   source ~/.zshrc
   ```

## What the Installation Does

- **Backup Protection**: Creates backups of your existing dotfiles in `~/.dotfiles_backup`
- **Homebrew Management**: Installs Homebrew (if not present) and all packages from `Brewfile`
- **Dotfiles Setup**: Creates symbolic links from your home directory to the dotfiles in this repo after Homebrew is ready
- **mise Tools**: Installs language runtimes and cloud CLIs from `.config/mise/config.toml`
- **Cursor Configuration**: Manages Cursor IDE settings, extensions, and custom commands
- **Git Configuration**: Configures Git if not already set up
- **Development Tools**: Sets up mise for managing multiple language versions without requiring it before installation

## Features

### Shell Configuration
- Custom zsh prompt showing username, architecture, and current directory
- Homebrew integration and completions
- mise for development environment management
- Auto-completions and suggestions

### Development Tools
- mise configuration for managing multiple language versions
- Homebrew package management setup
- Cloud CLIs managed by mise: AWS CLI, Azure CLI, and Google Cloud CLI
- Language/runtime tools managed by mise: Python, Node.js, Go, uv, and pnpm
- Node-based CLIs are declared in mise as well (`"npm:<package>" = "latest"` in `.config/mise/config.toml`): gws, gitnexus, portless, pyright, claude-code-monitor. Do not use a bare `npm install -g` — it disappears on the next Node upgrade and shadows the mise-managed copy on PATH
- Python CLIs (browser-use, shinkoku) are installed with `uv tool install` by `install.sh`
- Agent CLIs that update themselves stay out of mise and Homebrew. Each one comes from its own installer, which `install.sh` offers:
  - Claude Code: `curl -fsSL https://claude.ai/install.sh | bash` installs `~/.local/bin/claude`. It updates itself
  - Codex: `curl -fsSL https://chatgpt.com/codex/install.sh | sh` installs `~/.local/bin/codex`. Update it with `codex update`
  - opencode: `curl -fsSL https://opencode.ai/v2/install | bash` installs `~/.opencode/bin/opencode`, which `.zprofile` adds to PATH. Update it with `opencode upgrade`. `https://opencode.ai/install` and the Homebrew formula install OpenCode 1
  - pi: `curl -fsSL https://pi.dev/install.sh | sh` installs under `~/.pi/agent` (`install/` and `bin/`) and links `pi` into `~/.local/bin`. Update it with `pi update`. The installer pins transitive dependencies; `npm install -g` does not
- An npm copy of an agent CLI under mise breaks its updater. Codex takes mise's `node_modules` for a pnpm install, so `codex update` and Orca's Update button run `pnpm add -g` and fail
- PATH order: `~/.local/bin` is added *before* mise activates, so mise-managed tools win on name collisions (e.g. an installer dropping its own `node` into `~/.local/bin`) and project-level `mise.toml` pins apply as expected
- Docker Desktop managed by Homebrew cask

### portless (named `*.localhost` dev URLs)

`portless` (installed via mise) gives every dev server a stable `https://<app>.localhost` URL — and `https://<worktree>.<project>.localhost` inside a git worktree — instead of a port number, so parallel worktrees never fight over port 3000. Start apps with `portless run pnpm dev`.

One-time step on a new machine. It needs sudo, so run it in a real terminal (not through an agent):

```bash
scripts/install-portless-service.sh   # root launchd service on 443, no /etc/hosts edits
```

`portless service install` bakes the versioned node and portless paths into the launchd plist, so `mise up` used to break the service at the next boot. The script runs it and then points the plist at mise's `latest` links. Use the script instead of running `portless service install` directly. `portless service status` shows whether it is healthy.

### Cursor IDE Configuration
- IDE settings and preferences
- Installed extensions and their configurations
- Custom commands (like criticalthink.md)
- MCP server configurations (secure, environment variable-based)

### MCP Configuration
- **Secure configuration**: API keys managed via environment variables
- **Multi-tool support**: Unified configuration for Cursor and Claude Desktop/Code
- **Template-based**: JSON templates for Cursor/Claude
- **Setup script**: `./scripts/setup-mcp.sh` automatically configures both tools

### Agent Skills Management
- **Unified management**: Manage skills for Cursor, Claude Code, and Connex
- **List-based**: `skills-list.txt` for tracking installed skills
- **Installation script**: `./scripts/install-agent-skills.sh` for batch installation

### Package Management
- **Brewfile**: Automatically installs all your CLI tools, GUI apps, and utilities
- **Current packages**: gh, mise, Docker Desktop, yarn, zsh enhancements, and more
- **Easy expansion**: Add new packages by editing the Brewfile

## Managing Homebrew Packages

### Adding New Packages
Edit the `Brewfile` and add your desired packages:
```ruby
# CLI tools
brew "package-name"

# GUI applications  
cask "application-name"

# Mac App Store apps
mas "App Name", id: 123456789
```

### Updating Package List
When you install new packages manually, add them to the Brewfile by hand — it carries
comments explaining why some tools are deliberately *not* in Homebrew, and
`brew bundle dump --force` would erase them. `./update.sh` prints the diff between the
Brewfile and what is actually installed so you can see what to add:
```bash
cd ~/dotfiles
./update.sh                 # shows the Brewfile diff, then offers to commit
```

### Installing Packages on New Machine
The `install.sh` script automatically installs all packages from the Brewfile.

## Updating Your Dotfiles

### Easy Update (Recommended)
```bash
cd ~/dotfiles
./update.sh
```

This script will:
- Show the diff between the Brewfile and the packages actually installed
- Show you what changed in the repo and help you commit/push

The dotfiles themselves are symlinked from your home directory into this repo, so editing
`~/.zshrc`, `~/.zprofile`, `~/.zshenv` or anything under `~/.config/mise` etc. already edits
the tracked file — there is nothing to copy.

### Manual Update
When you modify your shell settings or install new packages:

```bash
cd ~/dotfiles

# Shell files are symlinks into this repo — edit them in place, nothing to copy

# Compare the Brewfile with what is installed (do not overwrite it)
brew bundle dump --force --formula --cask --tap --mas --file=Brewfile.new && diff -u Brewfile Brewfile.new; rm -f Brewfile.new

# Commit and push
git add .
git commit -m "Update: describe your changes"
git push
```

## MCP Configuration Setup

### Initial Setup

1. Set environment variables in `~/.zshrc` or `~/.zprofile`:
   ```bash
   export CONTEXT7_API_KEY="your-api-key-here"
   ```

2. Run the setup script:
   ```bash
   cd ~/dotfiles
   ./scripts/setup-mcp.sh
   ```

This will:
- Generate `mcp.json.local` (for Cursor/Claude)
- Create symlinks to both tools:
  - Cursor: `~/.cursor/mcp.json`
  - Claude Desktop/Code: `~/Library/Application Support/Claude/claude_desktop_config.json`
- Keep API keys secure (not in Git)

CodexはMCP設定を行いません。`~/.codex/config.toml`はこのリポジトリの`.codex/config.toml`へのsymlinkで、codexが書き戻す変更（プロジェクトの trust など）も実体側に入ります。

### Adding New MCP Servers

Edit `.config/mcp/mcp.json.template` and add your server configuration:
```json
{
  "mcpServers": {
    "server-name": {
      "command": "npx",
      "args": ["-y", "@package/server-name"],
      "env": {
        "API_KEY": "${API_KEY}"
      }
    }
  }
}
```

Then run `./scripts/setup-mcp.sh` again.

## Agent Skills Management

### Installing Skills

**Individual installation:**
```bash
npx skills add vercel-labs/agent-skills
```

**Batch installation:**
```bash
cd ~/dotfiles
./scripts/install-agent-skills.sh
```

### Managing Skills List

Edit `.config/agent-skills/skills-list.txt` to add/remove skills:
```
vercel-labs/agent-skills
owner/custom-skill-name
```

Then run the installation script to sync.

## Customization

Feel free to fork this repository and customize it for your own needs. The main files to modify are:

- `.zshrc` - Shell configuration
- `.zprofile` - Environment setup
- `.config/mise/` - Development tools configuration
- `.config/mcp/mcp.json.template` - MCP server configuration template
- `.config/agent-skills/skills-list.txt` - Agent skills list

## Backup

Your original dotfiles are automatically backed up to `~/.dotfiles_backup` during installation.

## Requirements

- macOS
- Git
- Command Line Tools for Git/Homebrew installation
- Zsh (default shell on modern macOS)
