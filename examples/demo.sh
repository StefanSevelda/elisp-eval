#!/bin/bash
# Comprehensive demonstration of elisp-eval capabilities

echo "=========================================="
echo "elisp-eval Demonstration"
echo "=========================================="
echo ""

echo "1. Evaluate simple expressions"
echo "------------------------------"
echo "(+ 1 2)" | ../elisp-eval eval . 2>/dev/null | jq -r '"Result: \(.result)"'
echo "(* 6 7)" | ../elisp-eval eval . 2>/dev/null | jq -r '"Result: \(.result)"'

echo ""
echo "2. List symbols in example file"
echo "------------------------------"
../elisp-eval list-symbols . test-functions.el 2>/dev/null | \
  jq -r '.symbols[] | "\(.kind): \(.name)"' | head -5

echo ""
echo "3. Get function details"
echo "------------------------------"
../elisp-eval list-symbols . test-functions.el 2>/dev/null | \
  jq '.symbols[] | select(.name == "test-create-agent")' | \
  jq -r '"Function: \(.name)\(.signature)\nDocs: \(.documentation)"'

echo ""
echo "4. Test a function from the file"
echo "------------------------------"
echo '(progn (load-file "examples/test-functions.el") (test-create-agent "Demo" "Task"))' | \
  ../elisp-eval eval . 2>/dev/null | jq -r '.result' | head -3

echo ""
echo "5. Find where a built-in is defined"
echo "------------------------------"
../elisp-eval find-definition . defun 2>/dev/null | \
  jq -r '"\(.symbol) is defined in \(.file):\(.line)"'

echo ""
echo "6. Check file syntax"
echo "------------------------------"
../elisp-eval lint . test-functions.el 2>/dev/null | \
  jq -r '"File: \(.file)\nErrors: \(.errors | length)\nWarnings: \(.warnings | length)"'

echo ""
echo "=========================================="
echo "Demo complete!"
echo "=========================================="
