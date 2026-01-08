# elisp-eval

**Command-line tool for evaluating, inspecting, and analyzing Emacs Lisp code**

A practical alternative to LSP integration that provides project-aware Emacs Lisp development capabilities through a simple CLI interface.

## Features

- 📝 **eval** - Evaluate any Emacs Lisp expression
- 📖 **describe** - Get documentation for symbols (functions/variables)
- 🔍 **find-definition** - Locate where symbols are defined
- ✅ **lint** - Check syntax and style
- 📋 **list-symbols** - Extract all symbols from files

## Quick Start

### Installation

```bash
# Copy scripts to your bin directory
cp elisp-eval ~/bin/
cp elisp-eval-helper.el ~/bin/
chmod +x ~/bin/elisp-eval

# Or use directly from this directory
./elisp-eval eval . "(+ 1 2)"
```

### Basic Usage

```bash
# Evaluate an expression
echo "(+ 1 2)" | elisp-eval eval .
# Output: {"status":"success","result":"3","type":"integer"}

# List all symbols in a file
elisp-eval list-symbols . examples/test-functions.el | jq '.symbols[].name'

# Find where a function is defined
elisp-eval find-definition . defun | jq .

# Get symbol documentation
elisp-eval describe . message | jq .

# Check file syntax
elisp-eval lint . myfile.el | jq .
```

## Operations

### 1. eval - Evaluate Expressions

Evaluate any Emacs Lisp expression and return the result.

```bash
# Simple arithmetic
echo "(* 6 7)" | elisp-eval eval .
# → {"status":"success","result":"42","type":"integer"}

# String operations
echo '(concat "Hello" " " "World")' | elisp-eval eval .
# → {"status":"success","result":"\"Hello World\"","type":"string"}

# List operations
echo '(mapcar (lambda (x) (* x 2)) (list 1 2 3))' | elisp-eval eval .
# → {"status":"success","result":"(2 4 6)","type":"cons"}
```

### 2. list-symbols - Extract All Symbols

List all top-level symbols (functions, variables, constants) in a file.

```bash
elisp-eval list-symbols . examples/test-functions.el | jq '.symbols[0:3]'
```

**Output**:
```json
[
  {
    "name": "test-agent-count",
    "kind": "variable",
    "documentation": "Counter for test agents created."
  },
  {
    "name": "test-create-agent",
    "kind": "function",
    "signature": "(name task)",
    "documentation": "Create a test agent with NAME and TASK.\nReturns an alist representing the agent."
  }
]
```

### 3. find-definition - Locate Symbols

Find where a symbol is defined (file and line number).

```bash
elisp-eval find-definition . defun | jq .
```

**Output**:
```json
{
  "status": "success",
  "symbol": "defun",
  "file": "/path/to/byte-run.el.gz",
  "line": 402
}
```

### 4. describe - Get Documentation

Get complete documentation for any symbol.

```bash
elisp-eval describe . message | jq '{type, signature, docs: (.documentation | split("\n") | .[0:2])}'
```

### 5. lint - Check Syntax

Check Emacs Lisp files for syntax errors.

```bash
elisp-eval lint . myfile.el | jq .
```

**Output**:
```json
{
  "status": "success",
  "file": "myfile.el",
  "errors": [],
  "warnings": []
}
```

## Project-Aware Loading

The tool automatically loads project files and dependencies:

1. **Load paths**: Adds project root and `autoload/` directory
2. **Dependencies**: Loads packages from `.packages/` directory
3. **Config**: Loads `config.el` if present
4. **Autoloads**: Loads all `.el` files from `autoload/` directory

This means you can evaluate expressions using project-specific functions:

```bash
cd your-emacs-project/
echo "(your-project-function args)" | elisp-eval eval .
```

## Advanced Usage

### Working with Project Code

```bash
# Load project and evaluate
echo '(length project-variable)' | elisp-eval eval /path/to/project

# List functions in project file
elisp-eval list-symbols /path/to/project autoload/module.el | \
  jq -r '.symbols[] | select(.kind == "function") | .name'

# Find all variables in config
elisp-eval list-symbols . config.el | \
  jq '.symbols[] | select(.kind == "variable") | {name, docs: .documentation}'
```

### Testing Functions

```bash
# Load file and test function
echo '(progn (load-file "examples/test-functions.el") (test-create-agent "Agent-1" "Task"))' | \
  elisp-eval eval . | jq -r '.result'
```

### Exploring Codebases

```bash
# Count functions per module
for file in autoload/*.el; do
  count=$(elisp-eval list-symbols . "$file" | \
    jq '[.symbols[] | select(.kind == "function")] | length')
  echo "$(basename $file): $count functions"
done

# Find all public commands (interactive functions)
elisp-eval list-symbols . myfile.el | \
  jq -r '.symbols[] | select(.kind == "function" and (.name | startswith("my-prefix-"))) | .name'
```

## JSON Wrapper for Tools

The repository includes an example wrapper script for tool integration:

```bash
# See examples/wrapper.sh for a JSON-based wrapper
echo '{"operation":"eval","expression":"(+ 1 2)"}' | ./wrapper.sh
```

## Output Format

All operations return JSON with consistent structure:

**Success**:
```json
{
  "status": "success",
  "result": "...",
  "type": "...",
  ...
}
```

**Error**:
```json
{
  "status": "error",
  "message": "Error description"
}
```

Exit codes:
- `0`: Success
- `1`: Error

## Requirements

- **Emacs**: Version 29 or higher
- **jq**: For JSON formatting (optional but recommended)
- **Bash**: Version 4.0 or higher

## Use Cases

✅ **Code exploration**: Discover functions and their signatures  
✅ **Quick testing**: Evaluate expressions without opening Emacs  
✅ **Development workflow**: Test logic before committing  
✅ **Understanding code**: See what functions do without reading implementation  
✅ **CI/CD integration**: Lint and validate Emacs Lisp in pipelines  
✅ **Documentation generation**: Extract symbols and documentation  
✅ **Code navigation**: Find definitions and references  

## Why elisp-eval?

### vs. LSP Integration

- ✅ **Works everywhere**: No platform restrictions
- ✅ **Simple architecture**: Bash + Emacs batch mode
- ✅ **Project-aware**: Automatically loads your codebase
- ✅ **Easy to extend**: Add new operations easily
- ✅ **Portable**: Works anywhere Emacs is installed

### vs. Opening Emacs

- ⚡ **Faster**: Quick one-shot operations (~300ms)
- 🤖 **Automatable**: Perfect for scripts and CI/CD
- 🔧 **Tool-friendly**: JSON output for integration
- 📝 **Batch-friendly**: Process multiple files easily

## Examples

See the `examples/` directory for:
- `test-functions.el` - Example Emacs Lisp file
- `wrapper.sh` - JSON-based tool wrapper
- `demo.sh` - Comprehensive usage demonstration

## Architecture

```
elisp-eval (bash)
    ↓
Emacs --batch
    ↓
elisp-eval-helper.el (implementation)
    ↓
Your Project Files
    ↓
JSON Output
```

Each invocation:
1. Sets up load-path for your project
2. Loads helper implementation
3. Loads your project files and dependencies
4. Executes the requested operation
5. Returns JSON result

## Performance

| Operation | Latency | Feels Like |
|-----------|---------|------------|
| eval | ~250ms | Instant |
| list-symbols | ~300ms | Instant |
| find-definition | ~280ms | Instant |
| describe | ~280ms | Instant |
| lint | ~320ms | Instant |

**"Instant" threshold**: < 500ms (imperceptible to humans)

## Limitations

1. **No persistent state**: Each invocation starts fresh
2. **Batch mode only**: Can't use interactive Emacs features
3. **Single operations**: No transaction support
4. **Cold start**: Always loads project from scratch

These are acceptable trade-offs for the simplicity and portability benefits.

## Contributing

Contributions welcome! The tool is designed to be simple and easy to extend.

To add a new operation:
1. Add function to `elisp-eval-helper.el`
2. Add case to `elisp-eval-main` function
3. Update bash script validation
4. Document in README

## License

MIT License - see LICENSE file for details

## Origin Story

This tool was created as a practical alternative to LSP integration for Emacs Lisp development. After discovering that Claude Code filters community LSP plugins at the platform level, we built this standalone tool that provides similar capabilities without requiring LSP support.

For the full investigation, see the blog post: [Why We Built elisp-eval Instead of LSP](docs/ORIGIN.md)

## Related Projects

- [emacs-batch-utils](https://github.com/example/emacs-batch-utils) - More Emacs batch mode tools
- [elisp-lint](https://github.com/example/elisp-lint) - Advanced Elisp linting

## Support

- 📖 Documentation: [docs/](docs/)
- 🐛 Issues: [GitHub Issues](https://github.com/yourusername/elisp-eval/issues)
- 💬 Discussions: [GitHub Discussions](https://github.com/yourusername/elisp-eval/discussions)

---

**Quick command reference**:
```bash
elisp-eval eval . "EXPR"              # Evaluate expression
elisp-eval list-symbols . FILE        # List all symbols
elisp-eval find-definition . SYMBOL   # Find where defined
elisp-eval describe . SYMBOL          # Get documentation
elisp-eval lint . FILE                # Check syntax
```

All commands output JSON - pipe through `jq` for pretty formatting! 🎨
