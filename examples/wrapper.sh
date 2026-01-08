#!/bin/bash
# Example JSON wrapper for elisp-eval
# Usage: echo '{"operation":"eval","expression":"(+ 1 2)"}' | ./wrapper.sh

set -euo pipefail

# Read JSON input
INPUT=$(cat)

# Parse operation and parameters
OPERATION=$(echo "$INPUT" | jq -r '.operation')
EXPR=$(echo "$INPUT" | jq -r '.expression // empty')
SYMBOL=$(echo "$INPUT" | jq -r '.symbol // empty')
FILE=$(echo "$INPUT" | jq -r '.file // empty')

# Project root (current directory)
PROJECT_ROOT="${PWD}"

# Execute based on operation
case "$OPERATION" in
    eval)
        [ -z "$EXPR" ] && { echo '{"status":"error","message":"expression required"}'; exit 1; }
        echo "$EXPR" | ../elisp-eval eval "$PROJECT_ROOT"
        ;;
    
    describe)
        [ -z "$SYMBOL" ] && { echo '{"status":"error","message":"symbol required"}'; exit 1; }
        ../elisp-eval describe "$PROJECT_ROOT" "$SYMBOL"
        ;;
    
    find-definition)
        [ -z "$SYMBOL" ] && { echo '{"status":"error","message":"symbol required"}'; exit 1; }
        ../elisp-eval find-definition "$PROJECT_ROOT" "$SYMBOL"
        ;;
    
    lint)
        [ -z "$FILE" ] && { echo '{"status":"error","message":"file required"}'; exit 1; }
        ../elisp-eval lint "$PROJECT_ROOT" "$FILE"
        ;;
    
    list-symbols)
        [ -z "$FILE" ] && { echo '{"status":"error","message":"file required"}'; exit 1; }
        ../elisp-eval list-symbols "$PROJECT_ROOT" "$FILE"
        ;;
    
    *)
        echo "{\"status\":\"error\",\"message\":\"Unknown operation: $OPERATION\"}"
        exit 1
        ;;
esac
