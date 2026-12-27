#!/usr/bin/env bash
# Install the ai-config plugin in Claude Code cloud sessions.
# settings.json declares the Morrison-Lab marketplace and enables
# ai-config@Morrison-Lab, but a declared plugin from an external source
# doesn't load until it is installed, and fresh cloud containers never
# install it.
# Local sessions install it once by hand, so this hook runs only remotely.
set -uo pipefail

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

plugin="ai-config@Morrison-Lab"
plugins_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins"

# claude.ai syncs the account's own ai-config copy into cloud containers.
# That copy already loads, and a second one doubles the hook list, after which
# a resumed session can refuse every tool call (Morrison-Lab/ai-config#6752).
# So install nothing beside it, and remove a copy an earlier session installed.
for synced in "$plugins_dir"/synced/*/ai-config/hooks/hooks.json; do
  [ -f "$synced" ] || continue
  if grep -q "\"$plugin\"" "$plugins_dir/installed_plugins.json" 2>/dev/null; then
    claude plugin uninstall "$plugin" --scope user >/dev/null 2>&1 ||
      echo "install-ai-config: could not uninstall $plugin beside the synced copy" >&2
  fi
  exit 0
done

if claude plugin list 2>/dev/null | grep -q "$plugin"; then
  exit 0
fi

claude plugin marketplace add Morrison-Lab/ai-config >/dev/null 2>&1 ||
  claude plugin marketplace update Morrison-Lab >/dev/null 2>&1 || true
claude plugin install "$plugin" >/dev/null 2>&1 ||
  echo "install-ai-config: could not install $plugin" >&2
exit 0
