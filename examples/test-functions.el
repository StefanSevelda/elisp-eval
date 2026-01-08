;;; test-functions.el --- Example functions for testing elisp-eval -*- lexical-binding: t; -*-

;; Copyright (C) 2026

;; Author: Test User
;; Keywords: test

;;; Commentary:

;; This file contains example functions to demonstrate the elisp-eval tool.

;;; Code:

(defvar test-agent-count 0
  "Counter for test agents created.")

(defvar test-colors '("red" "blue" "green" "yellow")
  "List of available test colors.")

(defun test-create-agent (name task)
  "Create a test agent with NAME and TASK.
Returns an alist representing the agent."
  (setq test-agent-count (1+ test-agent-count))
  `((id . ,test-agent-count)
    (name . ,name)
    (task . ,task)
    (status . pending)
    (color . ,(nth (mod test-agent-count (length test-colors)) test-colors))))

(defun test-get-agent-status (agent)
  "Get the status of AGENT."
  (alist-get 'status agent))

(defun test-mark-agent-complete (agent)
  "Mark AGENT as complete and return updated agent."
  (setf (alist-get 'status agent) 'completed)
  agent)

(defun test-list-pending-agents (agents)
  "Filter AGENTS list to only pending agents."
  (seq-filter (lambda (agent)
                (eq (alist-get 'status agent) 'pending))
              agents))

(defun test-count-by-status (agents)
  "Count agents in AGENTS by status.
Returns an alist of (status . count) pairs."
  (let ((counts '()))
    (dolist (agent agents)
      (let* ((status (alist-get 'status agent))
             (current-count (or (alist-get status counts) 0)))
        (setf (alist-get status counts) (1+ current-count))))
    counts))

(defun test-get-agent-colors ()
  "Return list of all available test colors."
  test-colors)

(defconst test-max-agents 10
  "Maximum number of test agents allowed.")

(provide 'test-functions)
;;; test-functions.el ends here
