#!/bin/bash

set -eux

# Claude Code は公式のネイティブインストーラで導入する。
# npm global（mise の node 配下）に入れると、mise が node = "latest" を上げた際に
# インストール先ごと PATH から外れて claude が消えるため、node に依存しない
# ネイティブ版を使う。インストール先は ~/.local/bin/claude で、PATH は
# config/zsh/.zshrc で通している。
# インストーラは導入済みなら最新版への更新として動作するため、再実行しても安全。
echo "Installing Claude Code (native installer)..."
curl -fsSL https://claude.ai/install.sh | bash

# MCP サーバは ~/.claude.json に保存され dotfiles で管理できないため、ここで登録する。
# 登録済みなら add がエラーになるので、get で存在確認してから追加する。
# このスクリプトは .zshrc を読まないため、インストール直後でも claude を呼べるよう PATH を通す。
export PATH="$HOME/.local/bin:$PATH"

# Notion（private / work 両ワークスペース）などの外部サービスは Executor 側のアプリとして接続し、
# Claude Code には Executor だけを登録する。サービスの認証情報は Executor 側で保持される。
# Executor 側の設定（https://app.executor.sh）:
#   - notion-private: https://mcp.notion.com/mcp をアカウント「Personal」（private ワークスペース）で接続
#   - notion-work   : https://mcp.notion.com/mcp をアカウント「Work」（work ワークスペース）で接続
EXECUTOR_SERVER_NAME="executor"
EXECUTOR_MCP_URL="https://mcp.executor.sh/mcp"

# 以前は Notion をワークスペースごとに直接登録していたため、移行時に削除する。
# notion は単一ワークスペース時代、notion-private / notion-work は mcp-remote 経由で登録していた名前。
for legacy_server_name in notion notion-private notion-work; do
  if claude mcp get "$legacy_server_name" >/dev/null 2>&1; then
    echo "Removing legacy $legacy_server_name MCP server..."
    claude mcp remove --scope user "$legacy_server_name"
  fi
done

if ! claude mcp get "$EXECUTOR_SERVER_NAME" >/dev/null 2>&1; then
  echo "Adding $EXECUTOR_SERVER_NAME MCP server..."
  claude mcp add --transport http --scope user "$EXECUTOR_SERVER_NAME" "$EXECUTOR_MCP_URL"
fi

# Executor へのサインインは CLI から行えないため、手順を案内する。
echo "Executor に未サインインの場合は、Claude Code で /mcp → executor → Authenticate を実行してください"
