;;; init.el -*- lexical-binding: t -*-
;; Load all custom config in custom.el, creating the file if missing
(setq custom-file (locate-user-emacs-file "custom.el"))
(load custom-file t)

;; Setting up melpa package manager
;; I've posted reddit post regarding this, so got the solution from there
(setopt package-archives
        '(("gnu" . "https://elpa.gnu.org/packages/")
          ("nongnu" . "https://elpa.nongnu.org/nongnu/")
          ("melpa-stable" . "https://stable.melpa.org/packages/")))

;; Setting melpa package priority to last
(setopt package-archive-priorities '(("gnu" . 30) ("nongnu" . 20) ("melpa-stable" . 10)))

;; Setting up my name and email address
(setq user-full-name "Harsh Vyapari")
(setq user-mail-address "harshvy5094@proton.me")

;; My eyes were hurting so I enabled wombat as my default theme.
(load-theme 'wombat t)

;; Setting comments to italic
(set-face-attribute 'font-lock-comment-face nil :slant 'italic)

;; Disabling tooltip mode
(tooltip-mode -1)

;; Toggle recent file tracking in emacs
(recentf-mode 1)

;; Setting up which-key, I need this, I really need this!
;; LINK: https://emacsredux.com/blog/2026/07/18/which-key-is-now-built-in/
(which-key-mode 1)
(setq which-key-idle-delay 0.5) ;; Show which key popup faster

;; Copy on mouse drag
(setq mouse-drag-copy-region t)

;; Disable the startup message
(setq inhibit-startup-message t)

;; Enable relative line number
(setq display-line-number-type 'relative)
(global-display-line-numbers-mode 1)

;; Enable completion preview mode
(global-completion-preview-mode 1)

;; Enable cursor line
;; (global-hl-line-mode 1)

;; Installing vertico (shows option vertically, instead of splitting minibuf window).
;; Watching this from linkarzu/proto emacs video
(use-package vertico
  :ensure t
  :config
  (vertico-mode 1))

;; Installing marginalia, a package to display more information in vertico
(use-package marginalia
  :ensure t
  :config
  (marginalia-mode 1))

;; Installing savehist (builtin package), a plugin to save your M-x recent history
(use-package savehist
  :ensure nil
  :config
  (savehist-mode 1))

;; Installing orderless, a plugin which allows me to randomly select from M-x
(use-package orderless
  :ensure t
  :config
  (setq completion-styles '(orderless basic))
  (setq completion-category-defaults nil))

;; Enable magit, an emacs version of lazygit but way much better
(use-package magit
  :ensure t
  :bind (("C-x g" . magit-status)
	 ("C-x M-g" . magit-dispatch)))   ; the "all commands" popup

;; Enable corfu with emacs completion-preview-mode, this is match made in heaven
(use-package corfu
  :ensure t
  :custom
  (corfu-auto t)    ; shows popup automatically
  (corfu-cycle t)   ; wraps around canddates
  (corfu-auto-delay 0.2)
  (corfu-auto-prefix 2)
  :init
  (global-corfu-mode)
  (corfu-popupinfo-mode))

;; Needed for TAB to trigger completion-at-point
(setq tab-always-indent 'complete)
;; Emacs 30+: hide commands that don't apply in the current mode
(setq read-extended-command-predicate #'command-completion-default-include-p)

;; Install helpful, A better help buffer, got this suggestion from reddit
(use-package helpful
  :ensure t
  :bind (("C-h f" . helpful-callable)
	 ("C-h v" . helpful-variable)
	 ("C-h k" . helpful-key)
	 ("C-h x" . helpful-command)))

;; Installing consult, a powerful search tool, which I desparately need
(use-package consult
  :ensure t
  :bind (
  	 ;; Recent files
  	 ("M-s M-r" . consult-recent-file)
  	 ;; A recursive ripgrep
  	 ("M-s M-s" . consult-ripgrep)
  	 ;; A recursive grep
  	 ("M-s M-g" . consult-grep)
  	 ;; Search for file names recursively
  	 ("M-s M-f" . consult-fd)
  	 ;; Search for the current buffer
  	 ("M-s M-l" . consult-line)
  	 ;; Switched to another buffer, or bookmarked file, or recently opened file
  	 ("M-s M-b" . consult-buffer)
  	 ;; Theme switcher
  	 ("M-s M-t" . consult-theme)
  	 ;; Full text search through info manuals
  	 ("M-s M-i" . consult-info)))

;; Installing toc-org, auto insert a table of contents based on :toc: property
(use-package toc-org
  :ensure t
  :hook (org-mode . toc-org-mode)
  :config
  (setq toc-max-depth 2))
