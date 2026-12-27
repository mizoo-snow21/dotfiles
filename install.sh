#!/bin/bash

# dotfiles installation script
set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles_backup"

set_brew_shellenv() {
    if [[ -x "/opt/homebrew/bin/brew" ]]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [[ -x "/usr/local/bin/brew" ]]; then
        eval "$(/usr/local/bin/brew shellenv)"
    fi
}

echo "🚀 Starting dotfiles installation..."
echo "Dotfiles directory: $DOTFILES_DIR"

# Create backup directory
if [ ! -d "$BACKUP_DIR" ]; then
    mkdir -p "$BACKUP_DIR"
    echo "📁 Created backup directory: $BACKUP_DIR"
fi

# Function to backup and create symlink
backup_and_link() {
    local source="$1"
    local target="$2"
    
    # Create target directory if it doesn't exist
    local target_dir=$(dirname "$target")
    if [ ! -d "$target_dir" ]; then
        mkdir -p "$target_dir"
    fi
    
    # Backup existing file/dir if it exists and is not a symlink
    if [ -e "$target" ] && [ ! -L "$target" ]; then
        echo "📋 Backing up $target"
        # basename だと ~/.codex/config.toml と rtk の config.toml が同じ名前になり後者が上書きする
        local backup="$BACKUP_DIR/$(echo "${target#$HOME/}" | tr / _).backup"
        [ -d "$target" ] && cp -r "$target" "$backup" || cp "$target" "$backup"
    fi
    
    # Remove existing file/symlink/dir
    if [ -e "$target" ] || [ -L "$target" ]; then
        rm -rf "$target"
    fi
    
    # Create symlink
    ln -s "$source" "$target"
    echo "🔗 Created symlink: $target -> $source"
}

# ==============================================================================
# Homebrew Setup
# ==============================================================================

echo "🍺 Setting up Homebrew..."

# Check if Homebrew is installed
if ! command -v brew &> /dev/null; then
    echo "📥 Homebrew not found. Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    set_brew_shellenv
else
    echo "✅ Homebrew is already installed"
    set_brew_shellenv
fi

# Install packages from Brewfile
if [[ -f "$DOTFILES_DIR/Brewfile" ]]; then
    echo "📦 Installing packages from Brewfile..."
    cd "$DOTFILES_DIR"
    brew bundle install
    echo "✅ Homebrew packages installation completed!"
else
    echo "⚠️  No Brewfile found. Skipping package installation."
fi

# ==============================================================================
# Dotfiles Setup
# ==============================================================================

echo ""
echo "📝 Installing dotfiles..."

backup_and_link "$DOTFILES_DIR/.zprofile" "$HOME/.zprofile"
backup_and_link "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
backup_and_link "$DOTFILES_DIR/.zshenv" "$HOME/.zshenv"
backup_and_link "$DOTFILES_DIR/.config/mise" "$HOME/.config/mise"
backup_and_link "$DOTFILES_DIR/.config/uv" "$HOME/.config/uv"
backup_and_link "$DOTFILES_DIR/.config/ghostty" "$HOME/.config/ghostty"
# .cursor はディレクトリ全体をリンクしない。chats/ projects/ agents/ plans/ など
# Cursor の実行時状態が同居しており、backup_and_link の rm -rf で消えるため。
# リポジトリで持つ意味があるサブディレクトリだけを個別にリンクする。
backup_and_link "$DOTFILES_DIR/.cursor/commands" "$HOME/.cursor/commands"
backup_and_link "$DOTFILES_DIR/.cursor/rules" "$HOME/.cursor/rules"
backup_and_link "$DOTFILES_DIR/.claude" "$HOME/.claude"
backup_and_link "$DOTFILES_DIR/.agents" "$HOME/.agents"
# .codex もディレクトリ全体はリンクしない。auth.json・sessions/・*.sqlite が同居している。
# config.toml は codex が書き戻すが、書き込みは symlink を辿るので実体側が更新される (2026-09-23 確認)。
# hooks.json は Orca が生成・管理するので持たない。skills/ は各スキルを ~/.claude/skills へ個別リンク済み。
backup_and_link "$DOTFILES_DIR/.codex/config.toml" "$HOME/.codex/config.toml"
backup_and_link "$DOTFILES_DIR/.codex/AGENTS.md" "$HOME/.codex/AGENTS.md"
backup_and_link "$DOTFILES_DIR/.codex/rules" "$HOME/.codex/rules"
# opencode: opencode.jsonc と plugins/ をリポジトリで持つ（node_modules は下の mise 節で入れる）
backup_and_link "$DOTFILES_DIR/.config/opencode" "$HOME/.config/opencode"
# pi は個別ファイル/ディレクトリをリンクする。~/.pi/agent には auth.json・sessions/・trust.json と
# インストーラの実体 (install/, bin/) が同居している。settings.json は持たない: pi がそこへ
# deviceId (ChatGPT ログインで端末 ID として送るインストール固有の UUID) を書き、消しても
# 作り直すため、公開リポジトリに載る (2026-10-12 確認)。extensions/rtk.ts は下の rtk 節で生成する
# skills/ は pi 専用（.pi/agent/skills）。pi でも使う skill だけを .claude/skills へリンクしている。
# ~/.agents/skills は pi が標準で読むので、下の "pi Packages Setup" 節で settings.json から除外する。
# agents/ は pi-pstack の同梱定義を使う。ユーザー定義があれば既存の agents/ はそのまま残す。
# mcp.json はローカル: ~/.claude.json を正本に scripts/setup-claude-code-mcp.sh が写す。
# pi packages は下の "pi Packages Setup" 節で入れる。
backup_and_link "$DOTFILES_DIR/.pi/agent/AGENTS.md" "$HOME/.pi/agent/AGENTS.md"          # pi 専用の指示。進め方は pstack に任せるので、Claude Code の CLAUDE.md は pi に読ませない
backup_and_link "$DOTFILES_DIR/.pi/agent/skills" "$HOME/.pi/agent/skills"
# pstack のロールごとのモデル（/setup-pstack と pstack_config が書く。リンク先へそのまま書き込まれる）
mkdir -p "$HOME/.pi/agent/pstack"
backup_and_link "$DOTFILES_DIR/.pi/agent/pstack/models.json" "$HOME/.pi/agent/pstack/models.json"
# pi-web-access がリンク先へ書き込む設定。API キーは公開リポジトリに載るので書かず、環境変数で渡す
backup_and_link "$DOTFILES_DIR/.pi/agent/web-search.json" "$HOME/.pi/agent/web-search.json"
mkdir -p "$HOME/.pi/agent/extensions"
for ext in "$DOTFILES_DIR"/.pi/agent/extensions/*.ts; do
  backup_and_link "$ext" "$HOME/.pi/agent/extensions/$(basename "$ext")"
done
# pi-lens は ~/.pi-lens にキャッシュ・ログが同居するので config.json だけをリンクする。
# Python の型チェック（pyright）は止め、ruff の lint と自動整形だけを使う（定義ジャンプは jedi が残る）
mkdir -p "$HOME/.pi-lens"
backup_and_link "$DOTFILES_DIR/.pi-lens/config.json" "$HOME/.pi-lens/config.json"

echo "✅ Dotfiles installation completed!"

# ==============================================================================
# mise Tools Setup
# ==============================================================================

echo ""
echo "🧰 Installing mise-managed tools..."
if command -v mise &> /dev/null; then
    mise install
    echo "✅ mise-managed tools installation completed!"
    # opencode の plugins/rtk.ts は @opencode/plugin を config dir 直下の node_modules から解決する
    if command -v npm &> /dev/null; then
        (cd "$DOTFILES_DIR/.config/opencode" && npm install --silent --no-audit --no-fund)
        echo "✅ opencode plugin dependencies installed"
    fi
    # Python は 3.12 に固定する（今どちらも動く版。新しい版では依存の wheel が無いことがある）
    for tool in browser-use "git+https://github.com/kazukinagata/shinkoku@607574d"; do
        if ! mise exec uv -- uv tool install --python 3.12 "$tool"; then
            echo "⚠️  uv tool install failed: $tool"
        fi
    done
else
    echo "⚠️  mise not found. Skipping mise tool installation."
fi

# ==============================================================================
# rtk Setup (LLM token compression proxy)
# ==============================================================================

echo ""
if command -v rtk &> /dev/null; then
    echo "🪚 Setting up rtk..."
    RTK_CONFIG_DIR="$HOME/Library/Application Support/rtk"
    mkdir -p "$RTK_CONFIG_DIR"
    backup_and_link "$DOTFILES_DIR/.config/rtk/config.toml" "$RTK_CONFIG_DIR/config.toml"
    rtk init -g --hook-only --auto-patch                 # Claude Code (RTK.md is tracked in .claude/)
    rtk init -g --agent pi                               # pi: ~/.pi/agent/extensions/rtk.ts
    # Cursor hook is NOT registered here. On this machine the hook fires without any
    # local registration (verified: hooks.json deleted, rtk hook-audit still counts
    # invocations), so adding one would only duplicate it. The allowlist entry below
    # is what actually makes Cursor work, and it is harmless when no hook fires.
    # Cursor evaluates its approval allowlist against the POST-hook command, so every
    # rewritten command needs `Shell(rtk)` allowlisted or headless dispatches reject
    # them all. Cursor's factory default allowlist is just ["Shell(ls)"].
    python3 - <<'RTKPY'
import json, pathlib
p = pathlib.Path.home() / ".cursor/cli-config.json"
if p.exists():
    d = json.loads(p.read_text())
    perm = d.setdefault("permissions", {"allow": [], "deny": []})
    if "Shell(rtk)" not in perm["allow"]:
        perm["allow"].append("Shell(rtk)")
        p.write_text(json.dumps(d, indent=2))
        print("  added Shell(rtk) to Cursor allowlist")
RTKPY
    # OpenCode は `rtk init --opencode` で入れない: rtk 0.49.0 の雛形は v1 API
    # (@opencode-ai/plugin) のままで opencode v2 では読めず、しかも上のリンクで入れた
    # v2 版 .config/opencode/plugins/rtk.ts を上書きしてしまう
    # Codex は `rtk init --codex` を使わない: Codex は AGENTS.md の @-import を展開せず
    # (2026-08-08 確認)、rtk が足す @RTK.md 参照は死んだ行になる。RTK の指示とレビュー時の
    # 例外は追跡している .codex/AGENTS.md に直書きしてある
    echo "✅ rtk hooks installed"
else
    echo "⚠️  rtk not found. Skipping rtk setup."
fi

# ==============================================================================
# Git Configuration
# ==============================================================================

echo ""
if ! git config --global user.name > /dev/null 2>&1; then
    echo "⚙️  Git configuration needed:"
    read -p "Enter your Git username: " git_username
    read -p "Enter your Git email: " git_email
    git config --global user.name "$git_username"
    git config --global user.email "$git_email"
    echo "✅ Git configuration completed!"
else
    echo "✅ Git is already configured"
fi

# ==============================================================================
# MCP Configuration Setup (Optional)
# ==============================================================================

echo ""
if [[ -f "$DOTFILES_DIR/scripts/setup-mcp.sh" ]]; then
    echo "🔧 MCP configuration setup available"
    read -p "Do you want to set up MCP configuration now? (y/N): " setup_mcp
    if [[ "$setup_mcp" =~ ^[Yy]$ ]]; then
        bash "$DOTFILES_DIR/scripts/setup-mcp.sh"
    else
        echo "⏭️  Skipping MCP configuration setup"
        echo "   You can run it later with: ./scripts/setup-mcp.sh"
    fi
fi

# ==============================================================================
# Agent Skills Setup (Optional)
# ==============================================================================

echo ""
if [[ -f "$DOTFILES_DIR/scripts/install-agent-skills.sh" ]]; then
    echo "📚 Agent skills setup available"
    read -p "Do you want to install agent skills now? (y/N): " setup_skills
    if [[ "$setup_skills" =~ ^[Yy]$ ]]; then
        bash "$DOTFILES_DIR/scripts/install-agent-skills.sh"
    else
        echo "⏭️  Skipping agent skills setup"
        echo "   You can run it later with: ./scripts/install-agent-skills.sh"
    fi
fi

# ==============================================================================
# Claude Code MCP Setup (Optional)
# ==============================================================================

echo ""
if [[ -f "$DOTFILES_DIR/scripts/setup-claude-code-mcp.sh" ]]; then
    echo "🔧 Claude Code MCP server setup available"
    read -p "Do you want to register Claude Code CLI MCP servers now? (y/N): " setup_cc_mcp
    if [[ "$setup_cc_mcp" =~ ^[Yy]$ ]]; then
        bash "$DOTFILES_DIR/scripts/setup-claude-code-mcp.sh"
    else
        echo "⏭️  Skipping Claude Code MCP setup"
        echo "   You can run it later with: ./scripts/setup-claude-code-mcp.sh"
    fi
fi

# ==============================================================================
# Claude Code Plugins Setup
# ==============================================================================

echo ""
if [[ -f "$DOTFILES_DIR/scripts/install-claude-plugins.sh" ]]; then
    echo "🔌 Claude Code plugins setup available"
    read -p "Do you want to install Claude Code plugins now? (y/N): " setup_plugins
    if [[ "$setup_plugins" =~ ^[Yy]$ ]]; then
        bash "$DOTFILES_DIR/scripts/install-claude-plugins.sh"
    else
        echo "⏭️  Skipping Claude Code plugins setup"
        echo "   You can run it later with: ./scripts/install-claude-plugins.sh"
    fi
fi

# ==============================================================================
# Claude Code Install (Optional)
# ==============================================================================

echo ""
if command -v claude &> /dev/null; then
    echo "✅ Claude Code already installed ($(claude --version 2>/dev/null | head -1))"
else
    echo "📦 Claude Code is not installed"
    read -p "Do you want to install Claude Code now (curl -fsSL https://claude.ai/install.sh | bash)? (y/N): " setup_claude
    if [[ "$setup_claude" =~ ^[Yy]$ ]]; then
        curl -fsSL https://claude.ai/install.sh | bash
        export PATH="$HOME/.local/bin:$PATH"
    else
        echo "⏭️  Skipping Claude Code install"
        echo "   You can run it later with: curl -fsSL https://claude.ai/install.sh | bash"
    fi
fi

# ==============================================================================
# Codex CLI Install (Optional)
# ==============================================================================

echo ""
if command -v codex &> /dev/null; then
    echo "✅ Codex CLI already installed ($(codex --version 2>/dev/null | head -1))"
else
    echo "📦 Codex CLI is not installed"
    read -p "Do you want to install Codex CLI now (curl -fsSL https://chatgpt.com/codex/install.sh | sh)? (y/N): " setup_codex
    if [[ "$setup_codex" =~ ^[Yy]$ ]]; then
        curl -fsSL https://chatgpt.com/codex/install.sh | sh
        export PATH="$HOME/.local/bin:$PATH"
    else
        echo "⏭️  Skipping Codex CLI install"
        echo "   You can run it later with: curl -fsSL https://chatgpt.com/codex/install.sh | sh"
    fi
fi

# ==============================================================================
# Cursor CLI Install (Optional)
# ==============================================================================

echo ""
if command -v cursor-agent &> /dev/null; then
    echo "✅ Cursor CLI already installed ($(cursor-agent --version 2>/dev/null | head -1))"
else
    echo "📦 Cursor CLI is not installed"
    read -p "Do you want to install Cursor CLI now (curl https://cursor.com/install -fsS | bash)? (y/N): " setup_cursor_cli
    if [[ "$setup_cursor_cli" =~ ^[Yy]$ ]]; then
        curl https://cursor.com/install -fsS | bash
        export PATH="$HOME/.local/bin:$PATH"
    else
        echo "⏭️  Skipping Cursor CLI install"
        echo "   You can run it later with: curl https://cursor.com/install -fsS | bash"
    fi
fi

# ==============================================================================
# opencode Install (Optional)
# ==============================================================================

echo ""
if command -v opencode &> /dev/null; then
    echo "✅ opencode already installed ($(opencode --version 2>/dev/null | head -1))"
else
    echo "📦 opencode is not installed"
    # /v2/install が OpenCode 2。/install は OpenCode 1 を入れる
    read -p "Do you want to install opencode now (curl -fsSL https://opencode.ai/v2/install | bash)? (y/N): " setup_opencode
    if [[ "$setup_opencode" =~ ^[Yy]$ ]]; then
        curl -fsSL https://opencode.ai/v2/install | bash
        export PATH="$HOME/.opencode/bin:$PATH"
        echo "   Next: run 'opencode auth login' for OpenCode Go and any other providers."
    else
        echo "⏭️  Skipping opencode install"
        echo "   You can run it later with: curl -fsSL https://opencode.ai/v2/install | bash"
    fi
fi

# ==============================================================================
# pi Install (Optional)
# ==============================================================================

echo ""
if command -v pi &> /dev/null; then
    echo "✅ pi already installed ($(pi --version 2>/dev/null))"
else
    echo "📦 pi (coding agent) is not installed"
    read -p "Do you want to install pi now (curl -fsSL https://pi.dev/install.sh | sh)? (y/N): " setup_pi
    if [[ "$setup_pi" =~ ^[Yy]$ ]]; then
        curl -fsSL https://pi.dev/install.sh | sh
        export PATH="$HOME/.local/bin:$PATH"
        echo "   Next: run 'pi', then /login (openai or anthropic) and /model to pick the default model."
        echo "   settings.json is not tracked (per-install deviceId), so the default model is not restored."
    else
        echo "⏭️  Skipping pi install"
        echo "   You can run it later with: curl -fsSL https://pi.dev/install.sh | sh"
    fi
fi

# ==============================================================================
# pi Packages Setup (Optional)
# ==============================================================================

echo ""
if command -v pi &> /dev/null; then
    pi_packages=(
        git:github.com/mizoo-snow21/pi-pstack@main
        git:github.com/DietrichGebert/ponytail
        npm:pi-lens
        npm:pi-web-access
        npm:pi-agent-browser
        git:github.com/Andy8647/pi-tidy
        npm:@upstash/context7-pi
        npm:pi-cache-optimizer
        # 先に読み込まれた拡張の変更しか要約リクエストに写せないので、最後に置く
        npm:pi-cached-compaction
    )
    echo "🔌 pi packages setup available"
    read -p "Do you want to install pi packages now? (y/N): " setup_pi_pkgs
    if [[ "$setup_pi_pkgs" =~ ^[Yy]$ ]]; then
        # pi-pstack が進め方と子エージェントを提供する。pi-subagents はツール名が競合するので入れない。
        # pi-pstack は自分のフォーク（本家 kkgogogo17/pi-pstack に、skill の呼び出し設定と「常に許可」を足したもの）を main で追う。
        for pkg in "${pi_packages[@]}"; do
            pi install "$pkg"
        done
        # Claude Code と共有の ~/.agents/skills を pi から外す（pstack の tdd / teach と同名の skill があり、そちらが優先されるため）
        pi_settings="$HOME/.pi/agent/settings.json"
        jq 'if ((.skills // []) | index("!~/.agents/skills/**")) then . else .skills = ((.skills // []) + ["!~/.agents/skills/**"]) end' "$pi_settings" > "$pi_settings.tmp" && mv "$pi_settings.tmp" "$pi_settings"
    else
        echo "⏭️  Skipping pi packages setup"
        echo "   You can run these commands later:"
        printf '   pi install %s\n' "${pi_packages[@]}"
    fi
fi

# ==============================================================================
# Codex Plugins Setup
# ==============================================================================

echo ""
if [[ -f "$DOTFILES_DIR/scripts/install-codex-plugins.sh" ]]; then
    echo "🔌 Codex plugins setup available"
    read -p "Do you want to install Codex plugins now? (y/N): " setup_codex_plugins
    if [[ "$setup_codex_plugins" =~ ^[Yy]$ ]]; then
        bash "$DOTFILES_DIR/scripts/install-codex-plugins.sh"
    else
        echo "⏭️  Skipping Codex plugins setup"
        echo "   You can run it later with: ./scripts/install-codex-plugins.sh"
    fi
fi

# ==============================================================================
# Final Setup
# ==============================================================================

echo ""
echo "🎉 Setup completed successfully!"
echo ""
echo "📋 What was installed:"
echo "  • Dotfiles (symlinked to $DOTFILES_DIR)"
echo "  • Homebrew packages from Brewfile"
echo "  • Git configuration"
echo "  • Claude Code plugins (if selected)"
echo ""
echo "🔄 Please restart your shell or run: source ~/.zprofile && source ~/.zshrc"
