#!/bin/bash
TARGET_NOTE=$1

if [ -z "$TARGET_NOTE" ]; then echo "Usage: ./prune_failure.sh 'Note_Name'"; exit 1; fi

# Move to a 'Graveyard' folder instead of deleting so the agent can see the failure history
obsidian move vault="Roblox Agent" file="$TARGET_NOTE" to="Graveyard/"
obsidian property:set vault="Roblox Agent" file="Graveyard/$TARGET_NOTE" name="status" value="DEPRECATED_FAILURE"

echo "💀 $TARGET_NOTE moved to Graveyard. Agent will now avoid this logic."
