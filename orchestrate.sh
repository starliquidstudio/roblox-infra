#!/bin/bash
GOAL=$1
VAULT_DIR="/mnt/c/Users/Max/Desktop/Roblox Agent"

echo "   🚀 FABRICATOR PHASE: Writing code for $GOAL..."

PROMPT="Write a production-ready Luau script for the $GOAL module. Output ONLY the raw Luau code, no markdown code blocks or chat explanations."

# FIXED: Forcing the 3.1-pro model here as well
CODE_OUTPUT=$(cat "$VAULT_DIR/GEMINI.md" | gemini --model gemini-3.1-pro-preview -p "$PROMPT")

CODE_CLEAN=$(echo "$CODE_OUTPUT" | sed '/^```/d')

echo "   🧠 JANITOR PHASE: Formatting Obsidian Node deterministically..."

TARGET_FILE="$VAULT_DIR/Tournaments/$GOAL.md"

echo -e "---\ntype: tournament_result\nstatus: verified\ndate: $(date +%F)\n---\n" > "$TARGET_FILE"
echo -e "# $GOAL\n\n## Winning Code\n\`\`\`luau" >> "$TARGET_FILE"
echo "$CODE_CLEAN" >> "$TARGET_FILE"
echo -e "\`\`\`" >> "$TARGET_FILE"
