;;; init.el --- Emacs Configuration for AI/ML/Data Engineering -*- lexical-binding: t -*-

;;; Commentary:
;; Complete Emacs configuration optimized for:
;; - AI/ML development (Python with uv/poetry, R)
;; - Data engineering (JSON, YAML, CSV)
;; - Cloud/DevOps (CloudFormation, Docker, Terraform)
;; - Modern tooling (LSP via Eglot, Tree-sitter, Git)
;; - LLM integration (gptel with Ollama)
;;
;; 2025 UPDATES
;; - Prefer "uv" over Poetry for Python shells; Poetry fallback
;; - Eglot uses ruff-lsp (pipx) for Python diagnostics
;; - Format-on-save with "ruff format"
;; - JSON handling: json-ts-mode for .json; json-mode for .jsonc/.har
;; - vterm guard simplified (modules check)
;; - macOS env via exec-path-from-shell (PATH, LIBRARY_PATH, CPATH, PKG_CONFIG_PATH)
;; - Clangd for C/C++; rustfmt on save; rust-analyzer via rustup
;; - Native-comp warnings quieted (after fixing toolchain paths)
;; - Org: minimal agenda (~/org/tasks.org), capture template, org-pomodoro

;;; Code:

;; ============================================================================
;; KEYBINDINGS & CLIPBOARD
;; ============================================================================
(setq select-enable-clipboard t
      select-enable-primary t
      save-interprogram-paste-before-kill t)

(when (eq system-type 'darwin)
  (setq mac-command-modifier 'super
        mac-option-modifier 'meta
        mac-right-option-modifier 'none)
  (global-set-key (kbd "s-x") 'kill-region)
  (global-set-key (kbd "s-c") 'kill-ring-save)
  (global-set-key (kbd "s-v") 'yank))

;; ============================================================================
;; BASIC SETTINGS & PERFORMANCE
;; ============================================================================
(setq user-full-name "Mike Hamilton"
      user-mail-address "mike.hamilton7@gmail.com")

(setq read-process-output-max (* 1024 1024)  ; 1MB
      process-adaptive-read-buffering nil)

(setq-default tab-width 4
              indent-tabs-mode nil
              require-final-newline t
              truncate-lines nil)

(setq backup-directory-alist `(("." . ,(concat user-emacs-directory "backups")))
      auto-save-file-name-transforms `((".*" ,(concat user-emacs-directory "auto-save/") t))
      custom-file (concat user-emacs-directory "custom.el")
      ring-bell-function 'ignore
      use-short-answers t
      confirm-kill-emacs 'yes-or-no-p)

(dolist (dir '("backups" "auto-save"))
  (let ((directory (concat user-emacs-directory dir)))
    (unless (file-exists-p directory)
      (make-directory directory t))))

;; ============================================================================
;; PACKAGE MANAGEMENT
;; ============================================================================
(require 'package)
(setq package-archives '(("melpa"  . "https://melpa.org/packages/")
                         ("elpa"   . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")))
(package-initialize)
(unless (package-installed-p 'use-package)
  (package-refresh-contents)
  (package-install 'use-package))
(require 'use-package)
(setq use-package-always-ensure t
      use-package-expand-minimally t)

;; ============================================================================
;; macOS ENV (PATH, LIBRARY_PATH, etc.)
;; ============================================================================
(when (eq system-type 'darwin)
  (use-package exec-path-from-shell
    :init
    (setq exec-path-from-shell-variables
          '("PATH" "MANPATH" "LIBRARY_PATH" "CPATH" "PKG_CONFIG_PATH"))
    (exec-path-from-shell-initialize)))


;; Quiet native-comp warnings (fix toolchain paths separately as needed)
(setq comp-async-report-warnings-errors nil)

;; ============================================================================
;; UI & APPEARANCE
;; ============================================================================
(use-package doom-themes
  :config
  (load-theme 'doom-one t)
  (doom-themes-visual-bell-config)
  (doom-themes-org-config))

(when (member "Hack Nerd Font" (font-family-list))
  (set-face-attribute 'default nil :font "Hack Nerd Font-16")
  (set-face-attribute 'fixed-pitch nil :font "Hack Nerd Font-16"))

(use-package doom-modeline
  :init (doom-modeline-mode 1)
  :config
  (setq doom-modeline-height 25
        doom-modeline-icon t
        doom-modeline-major-mode-icon t
        doom-modeline-minor-modes nil))

(use-package nerd-icons :if (display-graphic-p))

(setq display-line-numbers-type 'relative)
(global-display-line-numbers-mode 1)

(global-hl-line-mode 1)
(show-paren-mode 1)
(setq show-paren-delay 0)
(setq scroll-margin 3
      scroll-conservatively 101
      scroll-preserve-screen-position t
      auto-window-vscroll nil)

;; ============================================================================
;; COMPLETION STACK (Vertico / Orderless / Marginalia / Consult / Embark / Corfu / Cape)
;; ============================================================================
(use-package vertico
  :init (vertico-mode)
  :config (setq vertico-cycle t
                vertico-count 15))

(use-package orderless
  :config
  (setq completion-styles '(orderless basic)
        completion-category-defaults nil
        completion-category-overrides '((file (styles basic partial-completion)))))

(use-package marginalia
  :init (marginalia-mode)
  :config (setq marginalia-annotators '(marginalia-annotators-heavy marginalia-annotators-light nil)))

(use-package consult
  :bind (("C-c h" . consult-history)
         ("C-c k" . consult-kmacro)
         ("C-c m" . consult-mode-command)
         ("C-x b" . consult-buffer)
         ("C-x 4 b" . consult-buffer-other-window)
         ("C-x 5 b" . consult-buffer-other-frame)
         ("C-x r b" . consult-bookmark)
         ("M-y"   . consult-yank-pop)
         ("M-g g" . consult-goto-line)
         ("M-g M-g" . consult-goto-line)
         ("M-g o" . consult-outline)
         ("M-g m" . consult-mark)
         ("M-g k" . consult-global-mark)
         ("M-s d" . consult-find)
         ("M-s D" . consult-locate)
         ("M-s g" . consult-grep)
         ("M-s G" . consult-git-grep)
         ("M-s r" . consult-ripgrep)
         ("M-s l" . consult-line)
         ("M-s L" . consult-line-multi)
         ("M-s k" . consult-keep-lines)
         ("M-s u" . consult-focus-lines))
  :config (setq consult-narrow-key "<"))

(use-package embark
  :bind (("C-." . embark-act)
         ("C-;" . embark-dwim)
         ("C-h B" . embark-bindings))
  :config (setq prefix-help-command #'embark-prefix-help-command))

(use-package embark-consult
  :after (embark consult)
  :hook (embark-collect-mode . consult-preview-at-point-mode))

(use-package corfu
  :init (global-corfu-mode)
  :config (setq corfu-cycle t
                corfu-auto t
                corfu-auto-delay 0.2
                corfu-auto-prefix 2
                corfu-quit-no-match 'separator))

(use-package cape
  :init
  (add-to-list 'completion-at-point-functions #'cape-dabbrev)
  (add-to-list 'completion-at-point-functions #'cape-file)
  (add-to-list 'completion-at-point-functions #'cape-elisp-block))

(use-package savehist :ensure nil :init (savehist-mode))

;; ============================================================================
;; TREE-SITTER
;; ============================================================================
;; Tell Emacs where to fetch grammars
(setq treesit-language-source-alist
      '((json       "https://github.com/tree-sitter/tree-sitter-json")
        (yaml       "https://github.com/ikatyang/tree-sitter-yaml")
        (toml       "https://github.com/tree-sitter/tree-sitter-toml")
        (python     "https://github.com/tree-sitter/tree-sitter-python")
        (rust       "https://github.com/tree-sitter/tree-sitter-rust")
        (c          "https://github.com/tree-sitter/tree-sitter-c")
        (cpp        "https://github.com/tree-sitter/tree-sitter-cpp")
        (javascript "https://github.com/tree-sitter/tree-sitter-javascript")
        (typescript "https://github.com/tree-sitter/tree-sitter-typescript" "typescript" "tsx")))

(setq treesit-extra-load-path (list (expand-file-name "~/.emacs.d/tree-sitter/")))

;; Let treesit-auto fetch grammars on demand
(use-package treesit-auto
  :config
  (setq treesit-auto-install 'prompt)   ;; or t to auto-install without asking
  (treesit-auto-add-to-auto-mode-alist 'all)
  (global-treesit-auto-mode))

;; ============================================================================
;; LSP (Eglot)
;; ============================================================================
;; Put this near your Eglot config (top-level is fine)

(defun mh/eglot-python-contact (_interactive _project)
  "Prefer basedpyright, fallback to pyright, else nil."
  (cond
   ((executable-find "basedpyright-langserver")
    '("basedpyright-langserver" "--stdio"))
   ((executable-find "pyright-langserver")
    '("pyright-langserver" "--stdio"))
   (t nil)))

(with-eval-after-load 'eglot
  ;; Put ours first so it wins over defaults.
  (add-to-list 'eglot-server-programs
               `(python-ts-mode . mh/eglot-python-contact)))

(use-package eglot
  :ensure nil
  ;; The :hook approach is cleaner than separate add-hook calls
  :hook ((python-ts-mode . eglot-ensure)
         (rust-ts-mode . eglot-ensure)
         (json-ts-mode . eglot-ensure)
         (yaml-ts-mode . eglot-ensure)
         (typescript-ts-mode . eglot-ensure)
         (js-ts-mode . eglot-ensure)
         (c++-ts-mode . eglot-ensure)
         (c-ts-mode . eglot-ensure))
  :config
  (setq eglot-autoshutdown t
        eglot-sync-connect nil)
  (with-eval-after-load 'eglot
    (add-to-list 'eglot-server-programs
               `(python-ts-mode . ,(lambda ()
                                     (cond
                                      ((executable-find "basedpyright-langserver")
                                       '("basedpyright-langserver" "--stdio"))
                                      ((executable-find "pyright-langserver")
                                       '("pyright-langserver" "--stdio"))
                                      (t nil))))))

  (add-to-list 'eglot-server-programs
               '((c++-ts-mode c-ts-mode) . ("clangd"
                                            "--background-index"
                                            "--clang-tidy"
                                            "--header-insertion=never")))
  ;; Add these for JSON and YAML
  (add-to-list 'eglot-server-programs
               '(json-ts-mode . ("vscode-json-language-server" "--stdio")))
  (add-to-list 'eglot-server-programs
               '(yaml-ts-mode . ("yaml-language-server" "--stdio"))))

;; ============================================================================
;; PROGRAMMING LANGUAGES
;; ============================================================================

;; --- Python (uv preferred; poetry fallback; ruff format on save) ---
;; --- Python: env-first selection (conda/venv > uv > poetry > python3) ---

(defun mh/project-root ()
  (when-let ((proj (project-current nil)))
    (car (project-roots proj))))

(defun mh/project-has-file-p (fname)
  "Return non-nil if FNAME exists at a project root or any parent dir."
  (or (when-let ((root (mh/project-root)))
        (file-exists-p (expand-file-name fname root)))
      (locate-dominating-file default-directory fname)))


(defun mh/python-runner ()
  "Return (EXE ARGS) for the best Python runner for this buffer/project."
  (cond
   ;; If Emacs itself is already in a conda env, use that python explicitly
   ((getenv "CONDA_PREFIX")
    (list (expand-file-name "bin/python" (getenv "CONDA_PREFIX")) ""))

   ;; If Emacs itself is already in a venv, use that python explicitly
   ((getenv "VIRTUAL_ENV")
    (list (expand-file-name "bin/python" (getenv "VIRTUAL_ENV")) ""))

   ;; Prefer local .venv if present (common for uv/pip)
   (let ((root (or (locate-dominating-file default-directory ".venv")
                   (mh/project-root))))
     (when root
       (let ((py (expand-file-name ".venv/bin/python" root)))
         (when (file-executable-p py)
           (cl-return-from mh/python-runner (list py ""))))))

   ;; Project markers: prefer uv/poetry only when the project is actually using them
   ((mh/project-has-file-p "uv.lock")
    (list "uv" "run python"))
   ((mh/project-has-file-p "poetry.lock")
    (list "poetry" "run python"))

   (t (list "python3" ""))))

(defun mh/python-shell-setup ()
  (pcase-let ((`(,exe ,args) (mh/python-runner)))
    (setq-local python-shell-interpreter exe
                python-shell-interpreter-args args)))

(defun mh/project-root ()
  (or (locate-dominating-file default-directory "pyproject.toml")
      (when-let ((proj (project-current nil)))
        (car (project-roots proj)))
      default-directory))

(defun mh/project-venv-exec (exe)
  (let* ((root (mh/project-root))
         (cand (expand-file-name (format ".venv/bin/%s" exe) root)))
    (when (file-executable-p cand) cand)))

(defun mh/find-exec (exe)
  (or (mh/project-venv-exec exe)
      (executable-find exe)))

(defun mh/python-format-before-save ()
  (when (and (eq major-mode 'python-ts-mode)
             (buffer-file-name))
    (when-let* ((ruff (mh/find-exec "ruff"))
                (root (mh/project-root))
                (fname (buffer-file-name))
                (orig (current-buffer))
                (orig-point (point)))
      (let ((default-directory root))
        (with-temp-buffer
          (insert-buffer-substring orig)
          ;; Delete region input, replace with formatter output in this temp buffer.
          (let ((exit (call-process-region
                       (point-min) (point-max)
                       ruff t t nil
                       "format" "--stdin-filename" fname)))
            (when (zerop exit)
              (let ((formatted (buffer-string)))
                (with-current-buffer orig
                  (erase-buffer)
                  (insert formatted)
                  (goto-char (min orig-point (point-max))))))))))))

(use-package python
  :ensure nil
  :mode ("\\.py\\'" . python-ts-mode)
  :hook (python-ts-mode . mh/python-shell-setup)
  :hook (python-ts-mode . (lambda ()
                            (add-hook 'before-save-hook
                                      #'mh/python-format-before-save nil t))))

(use-package flymake-ruff
  :hook (python-ts-mode . (lambda ()
                            (add-hook 'eglot-managed-mode-hook
                                      #'flymake-ruff-load nil t))))

;; --- R (ESS) ---
(use-package ess
  :config
  (setq ess-use-flymake nil
        ess-use-company nil
        ess-eval-visibly 'nowait))

;; --- Rust ---
(use-package rust-ts-mode
  :ensure nil
  :mode "\\.rs\\'"
  :hook (rust-ts-mode . (lambda ()
                          (when (executable-find "rustfmt")
                            (add-hook 'before-save-hook #'rust-format-buffer nil t)))))

;; --- C/C++ ---
;; Ensure compile_commands.json is available for best results (CMake: -DCMAKE_EXPORT_COMPILE_COMMANDS=ON)

;; ============================================================================
;; DATA FORMATS
;; ============================================================================
(use-package json-ts-mode
  :ensure nil
  :mode "\\.json\\'"
  :config (setq json-ts-mode-indent-offset 2))

(use-package json-mode
  :mode "\\.jsonc\\'\\|\\.har\\'"
  :config (setq json-reformat:indent-width 2))

(use-package yaml-ts-mode :ensure nil :mode "\\.ya?ml\\'")
(use-package toml-ts-mode :ensure nil :mode "\\.toml\\'")
(use-package csv-mode     :mode "\\.csv\\'")

;; --- Markdown ---
(use-package markdown-mode
  :mode (("\\.md\\'"       . gfm-mode)       ;; GitHub-flavored for .md
         ("\\.markdown\\'" . markdown-mode))
  :init
  ;; Use pandoc if you have it (you already use ox-pandoc, so this is likely available)
  (setq markdown-command "pandoc")
  :hook
  (markdown-mode . visual-line-mode))


;; Table of contents helpers
(use-package markdown-toc
  :after markdown-mode)

;; Live-ish browser preview (uses your markdown-command)
(use-package markdown-preview-mode
  :after markdown-mode)

;; ============================================================================
;; CLOUD & DEVOPS
;; ============================================================================
(use-package cfn-mode
  :mode ("\\.template\\'" "\\.cloudformation\\'")
  :hook (cfn-mode . flycheck-mode))

(use-package docker :bind ("C-c d" . docker))
(use-package dockerfile-mode :mode "Dockerfile\\'")
(use-package terraform-mode :mode "\\.tf\\'")

;; ============================================================================
;; SYNTAX CHECKING
;; ============================================================================
(use-package flycheck
  :config
  (when (executable-find "cfn-lint")
    (flycheck-define-checker cfn-lint
      "CloudFormation linter using cfn-lint."
      :command ("cfn-lint" "-f" "parseable" source)
      :error-patterns
      ((warning line-start (file-name) ":" line ":" column ":"
                (+ digit) ":" (+ digit) ":"
                (id "W" (+ digit)) ":" (message) line-end)
       (error line-start (file-name) ":" line ":" column ":"
              (+ digit) ":" (+ digit) ":"
              (id "E" (+ digit)) ":" (message) line-end))
      :modes (cfn-mode yaml-mode))
    (add-to-list 'flycheck-checkers 'cfn-lint 'append)))

;; ============================================================================
;; DATABASE
;; ============================================================================
(use-package sql
  :ensure nil
  :config
  (setq sql-postgres-login-params '((user :default "postgres")
                                    (database :default "postgres")
                                    (server :default "localhost")
                                    (port :default 5432))))

;; ============================================================================
;; VERSION CONTROL
;; ============================================================================
(use-package magit
  :bind ("C-x g" . magit-status)
  :config (setq magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1))

(use-package diff-hl
  :init (global-diff-hl-mode)
  :hook ((magit-pre-refresh . diff-hl-magit-pre-refresh)
         (magit-post-refresh . diff-hl-magit-post-refresh)))

;; ============================================================================
;; ORG MODE: THE DIGITAL LAB NOTEBOOK
;; ============================================================================
;; --- Create Org directories if they don't exist ---
(dolist (dir '("~/org" "~/org/roam" "~/org/journal"))
  (unless (file-exists-p (expand-file-name dir))
    (make-directory (expand-file-name dir) t)))

(use-package org
  :mode ("\\.org\\'" . org-mode)
  :bind (("C-c l" . org-store-link)
         ("C-c a" . org-agenda)
         ("C-c c" . org-capture))
  :config
  ;; --- Global Setup ---
  (setq org-directory "~/org/"
        org-default-notes-file (concat org-directory "tasks.org")
        org-agenda-files (list (concat org-directory "tasks.org"))
        org-agenda-window-setup 'current-window
        org-startup-indented t
        org-startup-folded t
        org-hide-emphasis-markers t
        org-pretty-entities t
        org-log-done 'time
        org-todo-keywords '((sequence "TODO(t)" "DOING(i)" "|" "DONE(d)" "CANCELLED(c)")))

  ;; --- Python Babel Configuration ---
  (setq org-babel-python-executable "/Users/mikeh/venvs/data-science/bin/python")
  (setq org-babel-python-command "python -i") ; For interactive matplotlib
  (setq org-babel-default-header-args:python
        '((:session . "default")
          (:results . "output replace")
          (:exports . "both")))

  ;; --- Other Babel Languages ---
  (org-babel-do-load-languages 'org-babel-load-languages
                             '((python . t) (R . t) (sql . t) (shell . t)
                               (emacs-lisp . t) (js . t)))
  (defun org-babel-execute:json (body params) body)
  (defun org-babel-execute:xml  (body params) body)
  (defun org-babel-execute:yaml (body params) body)
  (defun org-babel-execute:toml (body params) body)

  ;; --- Capture Templates (Consider Expanding) ---
(setq org-capture-templates
      '(("t" "Todo" entry (file+headline "~/org/tasks.org" "Inbox")
         "* TODO %?\n  %U\n  %a")

        ("j" "Journal Entry" entry (file+olp+datetree "~/org/journal/journal.org")
         "* %<%I:%M %p> - %?"))))

;; --- Org Mode UI & UX Packages ---
(use-package org-modern
  :after org
  :hook (org-mode . org-modern-mode)
  :config (setq org-modern-table-vertical 1
                org-modern-table-horizontal 0.2))

(use-package org-fragtog
  :after org
  :hook (org-mode . org-fragtog-mode))

;; --- Org Mode Workflow Packages ---
(use-package org-roam
  :after org
  :bind (("C-c n l" . org-roam-buffer-toggle)
         ("C-c n f" . org-roam-node-find)
         ("C-c n i" . org-roam-node-insert)
         ("C-c n g" . org-roam-graph)
         ("C-c n c" . org-roam-capture))
  :config
  (setq org-roam-directory (file-truename "~/org/roam/")
        org-roam-capture-templates
        '(("n" "note" plain "%?"
           :target (file+head "${slug}.org" "#+title: ${title}\n\n")
           :unnarrowed t)))
  (org-roam-db-autosync-mode))


(use-package org-journal
  :after org
  :bind (("C-c n j" . org-journal-new-entry))
  :config
  (setq org-journal-dir "~/org/journal/"
        org-journal-date-format "%A, %d %B %Y"))

(use-package org-pomodoro
  :after org
  :bind (("C-c o" . org-pomodoro))
  :config
  (setq org-pomodoro-length 25
        org-pomodoro-short-break-length 5
        org-pomodoro-long-break-length 15
        org-pomodoro-long-break-frequency 4))

;; --- Org Mode Advanced Functionality ---
(use-package ob-ipython
  :after org
  :config
  (setq org-babel-default-header-args:ipython
        '((:results . "value html")
          (:exports . "both")
          (:session . "default"))))

(use-package ox-pandoc
  :after org)

(use-package org-roam-ui
  :after org-roam
  :config
  (setq org-roam-ui-sync-theme t
        org-roam-ui-follow t
        org-roam-ui-update-on-save t
        org-roam-ui-open-on-start t))
;; ============================================================================
;; LLM INTEGRATION
;; ============================================================================
(use-package gptel
  :bind (("C-c g" . gptel-chat))
  :config
  (when (executable-find "ollama")
    (setq gptel-backend (gptel-make-ollama "Ollama"
                          :host "localhost:11434"
                          :stream t
                          :models '("llama3:8b-instruct-q8_0" "nomic-embed-text"))
          gptel-model "llama3:8b-instruct-q8_0")))

;; ============================================================================
;; TERMINAL & SHELL
;; ============================================================================
(use-package vterm
  :if (featurep 'modules)
  :bind ("C-c t" . vterm))

(use-package shell-pop :bind ("C-c s" . shell-pop))

;; ============================================================================
;; PROJECT MANAGEMENT
;; ============================================================================
(use-package projectile
  :init (projectile-mode +1)
  :bind (:map projectile-mode-map ("C-c p" . projectile-command-map))
  :config
  (setq projectile-completion-system 'default
        projectile-indexing-method 'alien
        projectile-enable-caching t))

;; ============================================================================
;; UTILITIES & PRODUCTIVITY
;; ============================================================================
(use-package which-key
  :init (which-key-mode)
  :config (setq which-key-idle-delay 0.5))

(use-package recentf
  :ensure nil
  :init (recentf-mode)
  :config (setq recentf-max-saved-items 200
                recentf-max-menu-items 15))

(use-package helpful
  :bind (("C-h f" . helpful-callable)
         ("C-h v" . helpful-variable)
         ("C-h k" . helpful-key)
         ("C-h x" . helpful-command)))

(use-package avy
  :bind (("C-'" . avy-goto-char-timer)
         ("C-:" . avy-goto-line)))

(use-package multiple-cursors
  :bind (("C-S-c C-S-c" . mc/edit-lines)
         ("C->" . mc/mark-next-like-this)
         ("C-<" . mc/mark-previous-like-this)
         ("C-c C-<" . mc/mark-all-like-this)))

(use-package expand-region :bind ("C-=" . er/expand-region))

(use-package ace-window
  :bind ("M-o" . ace-window)
  :config (setq aw-dispatch-always t))

;; ============================================================================
;; FINAL SETUP
;; ============================================================================
(when (file-exists-p custom-file)
  (load custom-file))

(add-hook 'emacs-startup-hook
          (lambda ()
            (message "Emacs ready in %s with %d garbage collections."
                     (format "%.2f seconds"
                             (float-time (time-subtract after-init-time before-init-time)))
                     gcs-done)))

;;; init.el ends here
