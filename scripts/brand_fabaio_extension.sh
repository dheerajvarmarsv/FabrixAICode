#!/usr/bin/env bash
set -euo pipefail

# Brand the roo-code extension as Fabaio with custom defaults
# This script modifies the extension source before packaging
# Usage: scripts/brand_fabaio_extension.sh

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROO_DIR="$ROOT_DIR/roo-code"

if [[ ! -d "$ROO_DIR" ]]; then
  echo "ERROR: roo-code directory not found at $ROO_DIR" >&2
  exit 1
fi

echo "========================================="
echo "Branding Roo Code Extension as Fabaio"
echo "========================================="

cd "$ROO_DIR"

# 1. Update package.json display name and description
echo "✓ Updating extension metadata..."
if [[ -f "src/package.json" ]]; then
  # Update the English localization file
  if [[ -f "src/package.nls.json" ]]; then
    cat > "src/package.nls.json" << 'EOF'
{
	"extension.displayName": "Fabaio",
	"extension.description": "AI-powered coding assistant with LiteLLM integration.",
	"views.contextMenu.label": "Fabaio",
	"views.terminalMenu.label": "Fabaio",
	"views.activitybar.title": "Fabaio",
	"views.sidebar.name": "Fabaio",
	"command.newTask.title": "New Task",
	"command.mcpServers.title": "MCP Servers",
	"command.prompts.title": "Modes",
	"command.history.title": "History",
	"command.marketplace.title": "Marketplace",
	"command.openInEditor.title": "Open in Editor",
	"command.cloud.title": "Cloud",
	"command.settings.title": "Settings",
	"command.documentation.title": "Documentation",
	"command.openInNewTab.title": "Open In New Tab",
	"command.explainCode.title": "Explain Code",
	"command.fixCode.title": "Fix Code",
	"command.improveCode.title": "Improve Code",
	"command.addToContext.title": "Add To Context",
	"command.focusInput.title": "Focus Input Field",
	"command.setCustomStoragePath.title": "Set Custom Storage Path",
	"command.importSettings.title": "Import Settings",
	"command.terminal.addToContext.title": "Add Terminal Content to Context",
	"command.terminal.fixCommand.title": "Fix This Command",
	"command.terminal.explainCommand.title": "Explain This Command",
	"command.acceptInput.title": "Accept Input/Suggestion",
	"command.toggleAutoApprove.title": "Toggle Auto-Approve",
	"configuration.title": "Fabaio",
	"commands.allowedCommands.description": "Commands that can be auto-executed when 'Always approve execute operations' is enabled",
	"commands.deniedCommands.description": "Command prefixes that will be automatically denied without asking for approval. In case of conflicts with allowed commands, the longest prefix match takes precedence. Add * to deny all commands.",
	"commands.commandExecutionTimeout.description": "Maximum time in seconds to wait for command execution to complete before timing out (0 = no timeout, 1-600s, default: 0s)",
	"commands.commandTimeoutAllowlist.description": "Command prefixes that are excluded from the command execution timeout. Commands matching these prefixes will run without timeout restrictions.",
	"commands.preventCompletionWithOpenTodos.description": "Prevent task completion when there are open TODO items",
	"settings.vsCodeLmModelSelector.description": "Configure VS Code Language Model API selector",
	"settings.vsCodeLmModelSelector.vendor.description": "Model vendor",
	"settings.vsCodeLmModelSelector.family.description": "Model family",
	"settings.customStoragePath.description": "Custom path for storing Fabaio data",
	"settings.enableCodeActions.description": "Enable code action providers",
	"settings.autoImportSettingsPath.description": "Path to auto-import settings from"
}
EOF
  fi
  
  # Update output channel name in package.ts
  if [[ -f "src/shared/package.ts" ]]; then
    sed -i.bak 's/outputChannel:.*"Roo-Code"/outputChannel: process.env.PKG_OUTPUT_CHANNEL || "Fabaio"/' "src/shared/package.ts" || true
    rm -f "src/shared/package.ts.bak"
  fi
fi

# 2. Update welcome screen branding
echo "✓ Updating welcome screen..."
if [[ -f "webview-ui/src/components/welcome/RooHero.tsx" ]]; then
  cat > "webview-ui/src/components/welcome/RooHero.tsx" <<'EOF'
import { useState } from "react"

const RooHero = () => {
	const [imagesBaseUri] = useState(() => {
		const w = window as any
		return w.IMAGES_BASE_URI || ""
	})

	return (
		<div className="flex flex-col items-center justify-center pb-4 forced-color-adjust-none">
			<div className="text-center">
				<h1 className="text-4xl font-bold" style={{ color: "var(--vscode-foreground)" }}>
					Fabaio
				</h1>
				<p className="text-lg mt-2" style={{ color: "var(--vscode-descriptionForeground)" }}>
					AI-Powered Development Assistant
				</p>
			</div>
		</div>
	)
}

export default RooHero
EOF
fi

# 3. Update welcome translations
echo "✓ Updating welcome translations..."
if [[ -f "webview-ui/src/i18n/locales/en/welcome.json" ]]; then
  cat > "webview-ui/src/i18n/locales/en/welcome.json" << 'EOF'
{
	"greeting": "Welcome to Fabaio",
	"introduction": "Fabaio is your AI-powered development assistant, providing intelligent code completion, analysis, and automation.",
	"chooseProvider": "To get started, configure your AI provider below. We recommend using LiteLLM for the best experience.",
	"startRouter": "Quick Setup with LiteLLM",
	"routers": {
		"requesty": {
			"description": "Smart AI routing with automatic fallbacks",
			"incentive": "Free tier available"
		},
		"openrouter": {
			"description": "Access multiple AI models through one API"
		},
		"roo": {
			"description": "Roo Code Cloud integration",
			"incentive": "Managed service"
		}
	},
	"otherProviders": "Or choose from other providers",
	"continueSetup": "Continue Setup",
	"skipToMain": "Skip to main view"
}
EOF
fi

# 4. Set LiteLLM as default provider
echo "✓ Setting LiteLLM as default provider..."
if [[ -f "webview-ui/src/context/ExtensionStateContext.tsx" ]]; then
  # Backup first
  cp "webview-ui/src/context/ExtensionStateContext.tsx" "webview-ui/src/context/ExtensionStateContext.tsx.fabaiobak"
  
  # Use more robust sed replacement
  if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS sed
    sed -i '' 's/apiConfiguration: {}/apiConfiguration: { apiProvider: "litellm" }/g' "webview-ui/src/context/ExtensionStateContext.tsx"
  else
    # Linux/Git Bash sed
    sed -i 's/apiConfiguration: {}/apiConfiguration: { apiProvider: "litellm" }/g' "webview-ui/src/context/ExtensionStateContext.tsx"
  fi
fi

# 5. Create Fabaio logo asset if it doesn't exist
echo "✓ Ensuring Fabaio logo assets..."
mkdir -p "webview-ui/public/images"
if [[ -f "$ROOT_DIR/icons/fabcoder.svg" ]]; then
  cp "$ROOT_DIR/icons/fabcoder.svg" "webview-ui/public/images/fabaio-logo.svg"
fi
if [[ -f "$ROOT_DIR/icons/fabcoder.png" ]]; then
  cp "$ROOT_DIR/icons/fabcoder.png" "webview-ui/public/images/fabaio-logo.png"
  # Also update the extension icon
  mkdir -p "src/assets/icons"
  cp "$ROOT_DIR/icons/fabcoder.png" "src/assets/icons/icon.png"
fi

# 6. Update all localization files with Fabaio branding
echo "✓ Updating all localization files..."
for locale_file in src/package.nls.*.json; do
  if [[ -f "$locale_file" && "$locale_file" != "src/package.nls.json" ]]; then
    # Replace "Roo Code" with "Fabaio" in all locale files (combined sed to avoid file locks)
    sed -i.bak -e 's/"Roo Code"/"Fabaio"/g' -e 's/"Roo-Code"/"Fabaio"/g' -e 's/"RooCode"/"Fabaio"/g' "$locale_file" 2>/dev/null || true
    # Remove backup file if exists (ignore errors if locked)
    sleep 0.1  # Brief pause to ensure file handle released
    rm -f "${locale_file}.bak" 2>/dev/null || true
  fi
done

echo ""
echo "========================================="
echo "Fabaio Branding Applied Successfully!"
echo "========================================="
echo "Changes made:"
echo "  ✓ Extension name changed to 'Fabaio'"
echo "  ✓ Welcome screen updated"
echo "  ✓ LiteLLM set as default provider"
echo "  ✓ Fabaio logo assets installed"
echo "  ✓ All localizations updated"
echo ""
echo "Next: Build the extension with 'pnpm vsix'"
echo "========================================="

