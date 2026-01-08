# Installation Guide

## Quick Install

```bash
# Clone the repository
git clone https://github.com/StefanSevelda/elisp-eval.git ~/elisp-eval
cd ~/elisp-eval

# Copy to your bin directory
cp elisp-eval ~/bin/
cp elisp-eval-helper.el ~/bin/
chmod +x ~/bin/elisp-eval

# Verify installation
elisp-eval eval . "(+ 1 2)"
# Should output: {"status":"success","result":"3","type":"integer"}
```

## Alternative: Use Directly

You can use the tool directly without installing to `~/bin`:

```bash
cd ~/elisp-eval
./elisp-eval eval . "(+ 1 2)"
```

## Requirements

### Required

- **Emacs**: Version 29 or higher
  ```bash
  emacs --version
  ```

- **Bash**: Version 4.0 or higher
  ```bash
  bash --version
  ```

### Optional (Recommended)

- **jq**: For JSON formatting
  ```bash
  # macOS
  brew install jq
  
  # Ubuntu/Debian
  sudo apt-get install jq
  
  # Fedora
  sudo dnf install jq
  ```

## Verification

Run the demo to verify everything works:

```bash
cd examples/
./demo.sh
```

Expected output:
- Evaluate expressions: ✅
- List symbols: ✅
- Get function details: ✅
- Find definitions: ✅
- Check syntax: ✅

## Usage

### Basic Commands

```bash
# Evaluate expression
echo "(+ 1 2)" | elisp-eval eval .

# List symbols
elisp-eval list-symbols . file.el

# Find definition
elisp-eval find-definition . symbol-name

# Get documentation
elisp-eval describe . symbol-name

# Check syntax
elisp-eval lint . file.el
```

### With jq (Pretty Output)

```bash
# Pretty print JSON
elisp-eval list-symbols . file.el | jq .

# Extract specific fields
elisp-eval describe . message | jq '{type, signature}'

# Filter results
elisp-eval list-symbols . file.el | jq '.symbols[] | select(.kind == "function")'
```

## Integration with Projects

### Add to PATH

Add to your `~/.bashrc` or `~/.zshrc`:

```bash
export PATH="$HOME/bin:$PATH"
```

### Use in Scripts

```bash
#!/bin/bash
# Example: Count functions in all .el files

total=0
for file in *.el; do
  count=$(elisp-eval list-symbols . "$file" | \
    jq '[.symbols[] | select(.kind == "function")] | length')
  echo "$file: $count functions"
  total=$((total + count))
done
echo "Total: $total functions"
```

### Use in Makefiles

```makefile
.PHONY: lint
lint:
	@for file in *.el; do \
		echo "Linting $$file..."; \
		elisp-eval lint . "$$file" | jq -r 'if .errors | length > 0 then "FAIL" else "PASS" end'; \
	done

.PHONY: symbols
symbols:
	@elisp-eval list-symbols . $(FILE) | jq '.symbols[] | {name, kind, signature}'
```

## Troubleshooting

### "elisp-eval: command not found"

**Solution**: Make sure `~/bin` is in your PATH:
```bash
echo $PATH | grep -q "$HOME/bin" || export PATH="$HOME/bin:$PATH"
```

### "Permission denied"

**Solution**: Make the script executable:
```bash
chmod +x ~/bin/elisp-eval
```

### "elisp-eval-helper.el: No such file"

**Solution**: Both files must be in the same directory:
```bash
ls ~/bin/elisp-eval*
# Should show both files
```

### "Emacs not found"

**Solution**: Install Emacs:
```bash
# macOS
brew install emacs

# Ubuntu/Debian
sudo apt-get install emacs

# Fedora
sudo dnf install emacs
```

### Slow performance

**Normal behavior**: Each operation takes ~250-350ms due to Emacs startup. This is by design and feels instant for interactive use.

If operations take > 1 second, check:
- Emacs version (use latest)
- System load
- Large project files

## Uninstall

```bash
rm ~/bin/elisp-eval
rm ~/bin/elisp-eval-helper.el
```

## Next Steps

- Read [README.md](README.md) for detailed usage
- Try [examples/demo.sh](examples/demo.sh) for a comprehensive demonstration
- See [examples/wrapper.sh](examples/wrapper.sh) for tool integration
- Check [examples/test-functions.el](examples/test-functions.el) for a test file

## Getting Help

- Documentation: [README.md](README.md)
- Examples: [examples/](examples/)
- Issues: Open an issue on GitHub
