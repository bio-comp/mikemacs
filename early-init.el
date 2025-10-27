;;; early-init.el --- Early initialization -*- lexical-binding: t -*-

;;; Commentary:
;; Early init for Emacs 29–30, focused on fast startup and quiet native-comp.
;; - Disables implicit package init (we call it in init.el)
;; - Aggressive GC/file-handler throttling during startup, restored afterward
;; - GUI off early; pixel-precise frames; sane default size
;; - macOS niceties (titlebar, fullscreen, smooth wheel)
;; - Emacs 29/30-compatible native-comp settings (jit, async warnings)

;;; Code:

;; =============================================================================
;; PERFORMANCE: GC & file-name-handlers
;; =============================================================================
(setq gc-cons-threshold most-positive-fixnum
      gc-cons-percentage 0.6)

(defvar mh--saved-file-name-handler-alist file-name-handler-alist)
(setq file-name-handler-alist nil)

;; Restore after startup (use a short idle timer to avoid fighting early work)
(add-hook 'emacs-startup-hook
          (lambda ()
            (run-with-idle-timer
             0.5 nil
             (lambda ()
               (setq gc-cons-threshold 16777216   ; 16 MiB
                     gc-cons-percentage 0.1
                     file-name-handler-alist mh--saved-file-name-handler-alist)))))

;; =============================================================================
;; PACKAGE SYSTEM
;; =============================================================================
(setq package-enable-at-startup nil)  ; we'll (package-initialize) in init.el

;; =============================================================================
;; GUI OFF, FRAME HINTS
;; =============================================================================
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)

(when (fboundp 'menu-bar-mode)  (menu-bar-mode -1))
(when (fboundp 'tool-bar-mode)  (tool-bar-mode -1))
(when (fboundp 'scroll-bar-mode) (scroll-bar-mode -1))

(setq inhibit-startup-screen t
      inhibit-startup-message t
      initial-scratch-message nil
      ;; Properly silence the echo-area startup tip
      inhibit-startup-echo-area-message (user-login-name))

(setq frame-inhibit-implied-resize t
      frame-resize-pixelwise t)

(add-to-list 'default-frame-alist '(width . 120))
(add-to-list 'default-frame-alist '(height . 40))

;; =============================================================================
;; macOS specifics
;; =============================================================================
(when (eq system-type 'darwin)
  (add-to-list 'default-frame-alist '(ns-transparent-titlebar . t))
  (add-to-list 'default-frame-alist '(ns-appearance . dark))
  (setq ns-use-proxy-icon nil
        frame-title-format nil
        ns-use-native-fullscreen t
        ns-use-mwheel-momentum t
        ns-use-mwheel-acceleration t))

;; =============================================================================
;; NATIVE COMPILATION (Emacs 29/30 friendly)
;; =============================================================================
(when (and (fboundp 'native-comp-available-p) (native-comp-available-p))
  ;; Emacs 30 renamed many vars to the `comp-` prefix; keep both for compatibility.
  (cond
   ((boundp 'comp-jit-compilation)
    (setq comp-speed 2
          comp-jit-compilation t
          comp-async-report-warnings-errors nil)
    (when (fboundp 'startup-redirect-eln-cache)
      (startup-redirect-eln-cache (expand-file-name "eln-cache/" user-emacs-directory))))
   (t
    (setq native-comp-speed 2
          native-comp-jit-compilation t
          native-comp-async-report-warnings-errors nil)
    (when (fboundp 'startup-redirect-eln-cache)
      (startup-redirect-eln-cache (expand-file-name "eln-cache/" user-emacs-directory))))))

;; =============================================================================
;; ADDITIONAL STARTUP OPTIMIZATIONS
;; =============================================================================
(setq load-prefer-newer t)

;; If you use the `auto-compile` package, enable its modes after it loads
(with-eval-after-load 'auto-compile
  (when (fboundp 'auto-compile-on-load-mode) (auto-compile-on-load-mode 1))
  (when (fboundp 'auto-compile-on-save-mode) (auto-compile-on-save-mode 1)))

;; Reduce rendering overhead
(setq-default bidi-display-reordering nil
              bidi-paragraph-direction 'left-to-right
              bidi-inhibit-bpa t)

;; Suppress the default echo-area message
(defun display-startup-echo-area-message ()
  "Silence the startup echo-area message."
  (message ""))

;;; early-init.el ends here
