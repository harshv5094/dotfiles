;;; init.el -*- lexical-binding: t -*-
;; Load all custom config in custom.el, creating the file if missing
(setq custom-file (locate-user-emacs-file "custom.el"))
(load custom-file t)

;; Setting up melpa package manager
;; I've posted reddit post regarding this, so got the solution from there
(setopt package-archives
        '(("gnu" . "https://elpa.gnu.org/packages/")
          ("nongnu" . "https://elpa.nongnu.org/nongnu/")
          ("melpa-stable" . "https://stable.melpa.org/packages/")
	  ("melpa" . "https://melpa.org/packages/")))

;; Setting melpa package priority to last
(setopt package-archive-priorities '(("gnu" . 30) ("nongnu" . 20) ("melpa-stable" . 10) ("melpa" . 0)))

;; Setting up my name and email address
(setq user-full-name "Harsh Vyapari")
(setq user-mail-address "harshvy5094@proton.me")

;; My eyes hurt on light themes, so I'm using doom-gruvbox (dark).
(use-package doom-themes
  :ensure t
  :pin melpa
  :config
  (load-theme 'doom-gruvbox t)
  (doom-themes-org-config))

;; Setting comments to italic (after the theme loads, since themes reset faces)
(set-face-attribute 'font-lock-comment-face nil :slant 'italic)

;; A minimal statusline for quick and easy access
(use-package mood-line
:ensure t
:config
(mood-line-mode 1))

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

;; Setting up some basic keymaps for package.el
(use-package package
  :ensure nil
  :bind (:prefix "C-c p"
         :prefix-map my-package-map
         ("l" . list-packages)
         ("i" . package-install)
         ("d" . package-delete)
         ("r" . package-refresh-contents)
         ("u" . package-upgrade-all)    ; Emacs 29+
         ("U" . package-upgrade)        ; Emacs 29+
         ("a" . package-autoremove)
         ("v" . package-vc-install)))    ; Emacs 29+

;; Installing vertico (shows option vertically, instead of splitting minibuf window).
;; Watching this from linkarzu/proto emacs video
(use-package vertico
  :ensure t
  :bind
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
  (setq tab-always-indent 'complete) ;; Needed for tab to trigger completion-at-point
  (global-corfu-mode)
  (corfu-popupinfo-mode))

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
  :bind (:prefix "C-c s"
         :prefix-map my-consult-map
         ;; Recent files
         ("r" . consult-recent-file)
         ;; A recursive ripgrep
         ("s" . consult-ripgrep)
         ;; A recursive grep
         ("g" . consult-grep)
         ;; Search for file names recursively
         ("f" . consult-fd)
         ;; Search for the current buffer
         ("l" . consult-line)
         ;; Switched to another buffer, or bookmarked file, or recently opened file
         ("b" . consult-buffer)
         ;; Theme switcher
         ("t" . consult-theme)
         ;; Full text search through info manuals
         ("I" . consult-info)
	 ;; A heading search for emacs
	 ("i" . consult-imenu)))

;; Installing toc-org, auto insert a table of contents based on :toc: property
(use-package toc-org
  :ensure t
  :hook (org-mode . toc-org-mode)
  :config
  (setq toc-max-depth 2))
