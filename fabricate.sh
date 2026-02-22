#!/bin/bash
IDEA=$1
VAULT_DIR="/mnt/c/Users/Max/Desktop/Roblox Agent"

if [ -z "$GEMINI_API_KEY" ]; then echo "🚨 ERROR: API Key missing."; exit 1; fi

echo "🧠 ARCHITECT PHASE: Analyzing Game Concept (Reasoning: HIGH)..."

PROMPT="Concept: $IDEA. Break this down into exactly 3 to 5 core backend Luau systems needed. Output ONLY a comma-separated list of the system names using underscores (e.g., Physics_Weld,Round_Manager). No markdown, no spaces, no explanations."

# FIXED: Forcing the 3.1-pro model to avoid server traffic jams
SYSTEMS_CSV=$(cat "$VAULT_DIR/GEMINI.md" | gemini --model gemini-3.1-pro-preview -p "$PROMPT")

SYSTEMS_CSV=$(echo "$SYSTEMS_CSV" | tr -d ' ' | tr -d '\n' | tr -d '"' | tr -d '\`')
echo "📋 Systems Architected: $SYSTEMS_CSV"
IFS=',' read -ra SYSTEM_ARRAY <<< "$SYSTEMS_CSV"

MASTER_NAME=$(echo "$IDEA" | awk '{print $1"_"$2"_Master"}' | tr -d ':,."'\''')
MASTER_FILE="$VAULT_DIR/Tournaments/$MASTER_NAME.md"

mkdir -p "$VAULT_DIR/Tournaments"
echo -e "---\ntype: master_design\nstatus: fabricating\n---\n# Master Architecture\n\n" > "$MASTER_FILE"

for SYSTEM in "${SYSTEM_ARRAY[@]}"; do
    if [ -z "$SYSTEM" ]; then continue; fi
    echo "⚙️ Handing off $SYSTEM to orchestrate.sh..."
    ./orchestrate.sh "$SYSTEM"
    echo "* [[$SYSTEM]]" >> "$MASTER_FILE"

    echo "🔍 TESTING PHASE: Validating $SYSTEM..."
    SYSTEM_FILE="$VAULT_DIR/Tournaments/$SYSTEM.md"
    TMP_LUAU="/tmp/$SYSTEM.luau"
    
    awk '/^```luau/{flag=1; next} /^```/{flag=0} flag' "$SYSTEM_FILE" > "$TMP_LUAU"
    
    # 1. Luau Syntax Check
    /root/roblox-infra/.bin/luau-lsp analyze --definitions="$VAULT_DIR/globalTypes.d.lua" "$TMP_LUAU" 2>/tmp/stderr.txt
    LUAU_EXIT=$?
    LUAU_ERR=$(cat /tmp/stderr.txt)
    
    # 2. Rojo Dry-Run Sync
    rojo build -o /tmp/rojo_dryrun.rbxl 2>>/tmp/stderr.txt
    ROJO_EXIT=$?
    ROJO_ERR=$(cat /tmp/stderr.txt)
    
    if [ $LUAU_EXIT -ne 0 ] || [ $ROJO_EXIT -ne 0 ]; then
        echo "🚨 FAILURE DETECTED IN $SYSTEM"
        
        GRAVEYARD_FILE="/root/roblox-infra/Graveyard.md"
        CODE_BLOCK=$(cat "$TMP_LUAU")
        ERR_MSG="Luau Exit: $LUAU_EXIT\nRojo Exit: $ROJO_EXIT\n\nLuau Output:\n$LUAU_ERR\n\nRojo Output:\n$ROJO_ERR"
        
        cat <<EOF >> "$GRAVEYARD_FILE"

# Graveyard Autopsy

## Target System
$SYSTEM

## Attempted Code Block
\`\`\`luau
$CODE_BLOCK
\`\`\`

## Stderr/Failure Mode
\`\`\`
$ERR_MSG
\`\`\`

## The Lesson
EOF
        
        LESSON=$(gemini --model gemini-3.1-pro-preview -p "Autopsy this failure for $SYSTEM. Code: $CODE_BLOCK. Error: $ERR_MSG. Provide ONLY 'The Lesson' section content.")
        echo "$LESSON" >> "$GRAVEYARD_FILE"
        echo "✅ Autopsy recorded in Graveyard.md for $SYSTEM."
    fi
done

echo "🧹 Running Brain Fixer..."
./brain_fixer.sh

echo "✅ ENTIRE GAME FABRICATED. Check $MASTER_NAME in Obsidian."
