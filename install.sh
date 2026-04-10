#!/bin/bash
# Install thorough-test skill for Claude Code

SKILL_DIR="$HOME/.claude/skills/thorough-test"

# Create skill directory
mkdir -p "$SKILL_DIR/reference"

# Copy files
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cp "$SCRIPT_DIR/SKILL.md" "$SKILL_DIR/"
cp "$SCRIPT_DIR/reference/"*.md "$SKILL_DIR/reference/"

# Update base directory path in SKILL.md to match user's home
sed -i.bak "s|Base directory for this skill: .*|Base directory for this skill: $SKILL_DIR|" "$SKILL_DIR/SKILL.md"
rm -f "$SKILL_DIR/SKILL.md.bak"

echo "Installed to $SKILL_DIR"
echo ""
echo "Next steps:"
echo "  1. Make sure Playwright MCP is configured in your Claude Code settings"
echo "  2. Add --codegen none to your Playwright MCP args for token savings"
echo "  3. (Optional) Add Glance MCP for screenshot capabilities"
echo "  4. Say 'test this' or 'QA this' after building something"
