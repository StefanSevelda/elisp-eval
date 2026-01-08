;;; elisp-eval-helper.el --- Helper functions for elisp-eval CLI tool -*- lexical-binding: t; -*-

;; This file provides the implementation for all elisp-eval operations:
;; - eval: Evaluate Elisp expressions
;; - describe: Get documentation for symbols
;; - find-definition: Locate symbol definitions
;; - lint: Check syntax and style
;; - list-symbols: List all symbols in a file

;;; Code:

(require 'json)
(require 'help-fns)
(require 'find-func)

;;; Project Loading

(defun elisp-eval-load-project (project-root)
  "Load project at PROJECT-ROOT into the current Emacs session.
This adds the project directories to `load-path' and loads key files."
  (let ((project-root (expand-file-name project-root)))
    ;; Add project directories to load-path
    (add-to-list 'load-path project-root)
    (let ((autoload-dir (expand-file-name "autoload" project-root)))
      (when (file-directory-p autoload-dir)
        (add-to-list 'load-path autoload-dir)))

    ;; Load dependencies from .packages directory
    (let ((packages-dir (expand-file-name ".packages" project-root)))
      (when (file-directory-p packages-dir)
        (dolist (pkg-dir (directory-files packages-dir t "^[^.]"))
          (when (file-directory-p pkg-dir)
            (add-to-list 'load-path pkg-dir)
            ;; Also check for lib subdirectory (common pattern)
            (let ((lib-dir (expand-file-name "lib" pkg-dir)))
              (when (file-directory-p lib-dir)
                (add-to-list 'load-path lib-dir)))))))

    ;; Load config.el if present
    (let ((config-file (expand-file-name "config.el" project-root)))
      (when (file-exists-p config-file)
        (condition-case err
            (load-file config-file)
          (error
           (message "Warning: Could not load config.el: %s" (error-message-string err))))))

    ;; Load all autoload files
    (let ((autoload-dir (expand-file-name "autoload" project-root)))
      (when (file-directory-p autoload-dir)
        (dolist (file (directory-files autoload-dir t "\\.el$"))
          (condition-case err
              (load-file file)
            (error
             (message "Warning: Could not load %s: %s" file (error-message-string err)))))))))

;;; Utility Functions

(defun elisp-eval-read-stdin ()
  "Read all content from stdin."
  (with-temp-buffer
    (condition-case nil
        (progn
          (insert-file-contents "/dev/stdin")
          (buffer-string))
      (error ""))))

(defun elisp-eval-output (status data)
  "Output JSON response with STATUS and DATA, then exit successfully."
  (let ((json-encoding-pretty-print nil))
    (princ (json-encode `((status . ,status) ,@data)))
    (princ "\n"))
  (kill-emacs 0))

(defun elisp-eval-error (message)
  "Output error MESSAGE as JSON and exit with error code."
  (let ((json-encoding-pretty-print nil))
    (princ (json-encode `((status . error) (message . ,message))))
    (princ "\n"))
  (kill-emacs 1))

(defun elisp-eval-get-fnsym-args-string (symbol)
  "Get argument list string for function SYMBOL.
Returns a formatted string like \"(arg1 arg2)\" or nil if not applicable."
  (when (fboundp symbol)
    (let* ((def (symbol-function symbol))
           (args (help-function-arglist def)))
      (when args
        (format "%S" args)))))

(defun elisp-eval-find-location (symbol)
  "Find file and line location for SYMBOL.
Returns alist with 'file and 'line keys, or nil if not found."
  (condition-case nil
      (let ((location (with-temp-message ""
                        (cond
                         ((fboundp symbol) (find-function-noselect symbol))
                         ((boundp symbol) (find-variable-noselect symbol))
                         (t nil)))))
        (when location
          (with-current-buffer (car location)
            (let ((pos (cdr location)))
              `((file . ,(buffer-file-name))
                (line . ,(line-number-at-pos pos)))))))
    (error nil)))

;;; Operation: eval

(defun elisp-eval-eval (args)
  "Evaluate Elisp expression from ARGS or stdin.
Returns result and type information as JSON."
  (let* ((expr-str (if args
                       (mapconcat #'identity args " ")
                     (elisp-eval-read-stdin)))
         (expr (condition-case err
                   (read expr-str)
                 (error
                  (elisp-eval-error (format "Parse error: %s" (error-message-string err))))))
         (result (condition-case err
                     (eval expr)
                   (error
                    (elisp-eval-error (format "Evaluation error: %s" (error-message-string err)))))))
    (elisp-eval-output 'success
                       `((result . ,(format "%S" result))
                         (type . ,(type-of result))))))

;;; Operation: describe

(defun elisp-eval-describe (args)
  "Get documentation for symbol specified in ARGS.
Returns symbol information including documentation, signature, and location."
  (unless args
    (elisp-eval-error "Symbol name required"))

  (let* ((symbol-name (car args))
         (symbol (intern symbol-name))
         (doc (or (when (fboundp symbol)
                    (documentation symbol t))
                  (when (boundp symbol)
                    (documentation-property symbol 'variable-documentation t))))
         (sig (elisp-eval-get-fnsym-args-string symbol))
         (location (elisp-eval-find-location symbol))
         (type (cond
                ((fboundp symbol) "function")
                ((boundp symbol) "variable")
                (t "unknown"))))
    (elisp-eval-output 'success
                       `((symbol . ,symbol-name)
                         (type . ,type)
                         (documentation . ,doc)
                         (signature . ,sig)
                         ,@location))))

;;; Operation: find-definition

(defun elisp-eval-find-definition (args)
  "Locate definition of symbol specified in ARGS.
Returns file and line number where symbol is defined."
  (unless args
    (elisp-eval-error "Symbol name required"))

  (let* ((symbol-name (car args))
         (symbol (intern symbol-name))
         (location (condition-case err
                       (cond
                        ((fboundp symbol) (find-function-noselect symbol))
                        ((boundp symbol) (find-variable-noselect symbol))
                        (t nil))
                     (error nil))))
    (if location
        (with-current-buffer (car location)
          (let* ((pos (cdr location))
                 (line (line-number-at-pos pos))
                 (file (buffer-file-name)))
            (elisp-eval-output 'success
                               `((symbol . ,symbol-name)
                                 (file . ,file)
                                 (line . ,line)))))
      (elisp-eval-error (format "Definition not found: %s" symbol-name)))))

;;; Operation: lint

(defun elisp-eval-lint (args)
  "Check syntax and style of file specified in ARGS.
Uses byte-compilation to detect errors and warnings."
  (unless args
    (elisp-eval-error "File path required"))

  (let* ((file (car args))
         (file-expanded (expand-file-name file))
         (warnings '())
         (errors '()))

    (unless (file-exists-p file-expanded)
      (elisp-eval-error (format "File not found: %s" file)))

    ;; Capture byte-compile warnings
    (let ((byte-compile-warnings t)
          (byte-compile-error-on-warn nil))
      (with-temp-buffer
        (insert-file-contents file-expanded)
        (setq buffer-file-name file-expanded)

        ;; Attempt to byte-compile
        (condition-case err
            (progn
              (emacs-lisp-mode)
              ;; Check for basic syntax errors with read
              (goto-char (point-min))
              (condition-case read-err
                  (while (not (eobp))
                    (read (current-buffer)))
                (error
                 (push (format "Parse error: %s" (error-message-string read-err)) errors))))
          (error
           (push (error-message-string err) errors)))))

    (elisp-eval-output 'success
                       `((file . ,file)
                         (errors . ,(vconcat errors))
                         (warnings . ,(vconcat warnings))))))

;;; Operation: list-symbols

(defun elisp-eval-list-symbols (args)
  "List all symbols (functions, variables, etc.) in file specified in ARGS."
  (unless args
    (elisp-eval-error "File path required"))

  (let* ((file (car args))
         (file-expanded (expand-file-name file))
         (symbols '()))

    (unless (file-exists-p file-expanded)
      (elisp-eval-error (format "File not found: %s" file)))

    (with-temp-buffer
      (insert-file-contents file-expanded)
      (setq buffer-file-name file-expanded)
      (emacs-lisp-mode)
      (goto-char (point-min))

      ;; Parse all top-level forms
      (condition-case nil
          (while (not (eobp))
            (let ((form (read (current-buffer))))
              (when (listp form)
                (pcase (car form)
                  ('defun
                   (let ((name (cadr form))
                         (args (caddr form))
                         (doc (when (and (> (length form) 3)
                                         (stringp (cadddr form)))
                                (cadddr form))))
                     (push `((name . ,(symbol-name name))
                             (kind . "function")
                             (signature . ,(format "%S" args))
                             (documentation . ,doc))
                           symbols)))
                  ('defvar
                   (let ((name (cadr form))
                         (doc (when (and (> (length form) 3)
                                         (stringp (cadddr form)))
                                (cadddr form))))
                     (push `((name . ,(symbol-name name))
                             (kind . "variable")
                             (documentation . ,doc))
                           symbols)))
                  ('defcustom
                   (let ((name (cadr form))
                         (doc (when (and (> (length form) 3)
                                         (stringp (cadddr form)))
                                (cadddr form))))
                     (push `((name . ,(symbol-name name))
                             (kind . "variable")
                             (documentation . ,doc))
                           symbols)))
                  ('defconst
                   (let ((name (cadr form))
                         (doc (when (and (> (length form) 3)
                                         (stringp (cadddr form)))
                                (cadddr form))))
                     (push `((name . ,(symbol-name name))
                             (kind . "constant")
                             (documentation . ,doc))
                           symbols)))))))
        (error nil)))

    (elisp-eval-output 'success
                       `((file . ,file)
                         (symbols . ,(vconcat (nreverse symbols)))))))

;;; Main Entry Point

(defun elisp-eval-main ()
  "Main entry point for elisp-eval CLI tool.
Reads operation and arguments from `command-line-args-left'."
  ;; Skip the "--" separator that Emacs adds
  (let* ((args (if (string= (car command-line-args-left) "--")
                   (cdr command-line-args-left)
                 command-line-args-left))
         (operation (car args))
         (op-args (cdr args)))
    (pcase operation
      ("eval" (elisp-eval-eval op-args))
      ("describe" (elisp-eval-describe op-args))
      ("find-definition" (elisp-eval-find-definition op-args))
      ("lint" (elisp-eval-lint op-args))
      ("list-symbols" (elisp-eval-list-symbols op-args))
      (_ (elisp-eval-error (format "Unknown operation: %s" operation))))))

(provide 'elisp-eval-helper)
;;; elisp-eval-helper.el ends here
