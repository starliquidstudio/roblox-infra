#!/bin/bash
# Phase 1: Hardware Capping Script
MAX_RAM_PERCENT=80
MAX_CPU_PERCENT=90

while true; do
    FREE_RAM=$(free | grep Mem | awk '{print $4/$2 * 100.0}')
    CPU_LOAD=$(top -bn1 | grep "Cpu(s)" | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | awk '{print 100 - $1}')

    if (( $(echo "$FREE_RAM < (100 - $MAX_RAM_PERCENT)" | bc -l) )) || (( $(echo "$CPU_LOAD > $MAX_CPU_PERCENT" | bc -l) )); then
        echo "⚠️ Hardware Cap Reached! Throttling tasks..."
        # Signal to GNU Parallel to slow down or wait
    fi
    sleep 2
done
