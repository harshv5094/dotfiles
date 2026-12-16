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

;; My eyes hurt on light themes, so I'm using doom-gruvbox (dark).
(use-package doom-themes
  :ensure t
  :pin melpa
  :custom
  (doom-themes-enable-bold t)
  (doom-themes-enable-italic t)
  :config
  (load-theme 'doom-gruvbox t)
  (doom-themes-org-config)
  (custom-theme-set-faces
   'user
   '(font-lock-comment-face ((t (:slant italic))))
   '(font-lock-doc-face ((t (:slant italic))))))

;; A minimal statusline with only strictly necessary information.
;; I love it! It's so clutter free.
(use-package doom-modeline
  :ensure t
  :init
  (doom-modeline-mode 1)
  :config
  (setq doom-modeline-height 25)
  (setq doom-modeline-bar-width 4)
  (setq doom-modeline-icon nil)
  (setq doom-modeline-unicode-fallback nil))

;; A custom greeting function to print greeting function
(defun my/dashboard-greeting ()
  "Return a time-of-day greeting for the current user."
  (let* ((hour (string-to-number (format-time-string "%H")))
         (greeting (cond ((< hour 12) "Good morning")
                         ((< hour 18) "Good afternoon")
                         (t           "Good evening"))))
    (format "%s, %s" greeting user-login-name)))

;; Installing dashboard, It's way better than an empty scratch buffer
(use-package dashboard
  :ensure t
  :config
  (setq dashboard-banner-logo-title (my/dashboard-greeting))
  (setq dashboard-center-content t) ; Center the contents of dashboard
  (setq dashboard-startup-banner (locate-user-emacs-file "banner.txt")) ; Setting up ascii art emacs banner
  (dashboard-setup-startup-hook)) ; A hook to start dashboard

;; Setting up some qol options in emacs package
;; I got this information from a comment on the reddit article I posted.
(use-package emacs
  :ensure nil
  :custom
  (user-full-name "Harsh Vyapari")                ; Setting up my name and email address
  (user-mail-address "harshvy5094@proton.me")
  (inhibit-startup-message t)                     ; Disable the startup message
  (display-line-numbers-type 'relative)           ; Enable relative line number
  (mouse-drag-copy-region t)                      ; Copy on mouse drag
  (tab-always-indent 'complete)                   ; Needed for tab to trigger completion-at-point
  :config
  (tooltip-mode -1)                               ; Disabling tooltip mode
  (recentf-mode 1)                                ; Toggle recent file tracking in emacs
  (which-key-mode 1)                              ; Enable which key mode
  (global-display-line-numbers-mode 1)            ; Enable line numbers globally
  (global-hl-line-mode 1))                        ; Enable cursor line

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
  (setq tab-always-indent 'complete) ; Needed for tab to trigger completion-at-point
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
		 ("r" . consult-recent-file) ; Recent files
		 ("s" . consult-ripgrep) ; A recursive ripgrep
		 ("g" . consult-grep) ; A recursive grep
		 ("f" . consult-fd) ; Search for file names recursively
		 ("l" . consult-line) ; Search for the current 
		 ("b" . consult-buffer) ; Switched to another buffer, or bookmarked file, or recently opened 
		 ("t" . consult-theme) ; Theme switcher
		 ("I" . consult-info) ; Full text search through info manuals
		 ("i" . consult-imenu))) ; A heading search for emacs

;; Installing toc-org, auto insert a table of contents based on :toc: property
(use-package toc-org
  :ensure t
  :hook (org-mode . toc-org-mode)
  :config
  (setq toc-org-max-depth 2))
