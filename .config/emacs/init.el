;;; init.el -*- lexical-binding: t -*-
;; Load all custom config in custom.el, creating the file if missing
(setq custom-file (locate-user-emacs-file "custom.el"))
(load custom-file t)

;; Setting up melpa and melpa-stable package archives
;; I've posted reddit post regarding this, so got the solution from there
(setopt package-archives
        '(("gnu" . "https://elpa.gnu.org/packages/")
          ("nongnu" . "https://elpa.nongnu.org/nongnu/")
          ("melpa-stable" . "https://stable.melpa.org/packages/")
	  ("melpa" . "https://melpa.org/packages/")))

;; I'm setting priorities for package-archives here, with this order:
;;          gnu, nongnu, melpa-stable and melpa 
(setopt package-archive-priorities '(("gnu" . 30) ("nongnu" . 20) ("melpa-stable" . 10) ("melpa" . 0)))

;; So, I'm installing 'doom-themes' for 'doom-gruvbox' (my whole dotfiles has the same theme).
;; This theme has saved me from being blind!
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

;; Setting up doom-modeline, which is used by 'doom-emacs'.
;; I've configured it to be minimal and use 'ascii' for symbols instead of 'icons' and 'unicode'
(use-package doom-modeline
  :ensure t
  :init
  (doom-modeline-mode 1)
  :config
  (setq doom-modeline-height 25)
  (setq doom-modeline-bar-width 4)
  (setq doom-modeline-icon nil)
  (setq doom-modeline-unicode-fallback nil))

;; A custom greeting function to print greeting function, inspiration is from my neovim 'mini.starter'.
(defun my/dashboard-greeting ()
  "Return a time-of-day greeting for the current user."
  (let* ((hour (string-to-number (format-time-string "%H")))
         (greeting (cond ((< hour 12) "Good morning")
                         ((< hour 18) "Good afternoon")
                         (t           "Good evening"))))
    (format "%s, %s" greeting user-login-name)))

;; Setting up 'dashboard', to be minimal and useful, like my 'mini.starter'
(use-package dashboard
  :ensure t
  :config
  (setq dashboard-banner-logo-title (my/dashboard-greeting)) ; Calling my dashboard function
  (setq dashboard-center-content t) ; Center the contents of dashboard
  (setq dashboard-startup-banner (locate-user-emacs-file "banner.txt")) ; Setting up ascii art emacs banner
  (dashboard-setup-startup-hook)) ; A hook to start dashboard

;; Setting up some qol options using 'emacs' package (didn't know this was a thing!).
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
  (xterm-mouse-mode 1)                            ; Enable mouse mode (needed for terminal)
  (global-display-line-numbers-mode 1)            ; Enable line numbers globally
  (global-hl-line-mode 1)                         ; Enable cursor line
  (require 'server)                               ; Enable emacsclient support
  (unless (or noninteractive (daemonp) (server-running-p)) ; Let daemon mode start its own server
    (server-start)))

;; Setting up some basic keymaps for 'package.el'.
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

;; Setting up 'vertico', which shows option vertically.
;; It's way better than 'minibuf' which shows options horizontally.
(use-package vertico
  :ensure t
  :config
  (vertico-mode 1))

;; Setting up 'marginalia', which fills the empty space left by vertico with useful information.
;; 'vertico' and 'marginalia' are really match made in heaven.
(use-package marginalia
  :ensure t
  :config
  (marginalia-mode 1))

;; Setting up 'savehist' (builtin package), It persist your M-x recent history in 'history' file.
(use-package savehist
  :ensure nil
  :config
  (savehist-mode 1))

;; Setting up 'orderless', a plugin which allows me to randomly select from 'M-x'.
(use-package orderless
  :ensure t
  :config
  (setq completion-styles '(orderless basic))
  (setq completion-category-defaults nil))

;; Setting up 'magit', an emacs version of lazygit but way much better
(use-package magit
  :ensure t
  :bind (("C-x g" . magit-status)
	 ("C-x M-g" . magit-dispatch)))   ; the "all commands" popup

;; Setting up 'corfu', a lightweight popup completion which is very useful.
(use-package corfu
  :ensure t
  :custom
  (corfu-auto t)    ; shows popup automatically
  (corfu-cycle t)   ; wraps around canddates
  (corfu-auto-delay 0.2)
  :init
  (global-corfu-mode)
  (corfu-popupinfo-mode))

;; Setting up 'helpful', basically a very useful dynamic help searching option.
(use-package helpful
  :ensure t
  :bind (("C-h f" . helpful-callable)
	 ("C-h v" . helpful-variable)
	 ("C-h k" . helpful-key)
	 ("C-h x" . helpful-command)))

;; Setting up 'consult', a powerful search tool, it's like your butler, which helps you to do your work.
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
		 ("i" . consult-outline))) ; A heading search for emacs using outline

(use-package markdown-mode
  :ensure t
  :mode ("\\.\\(md\\|markdown\\)\\'" . gfm-mode)
  :init (setq markdown-command "multimarkdown")
  :bind (:map markdown-mode-map
              ("C-c C-e" . markdown-do)))

;; Setting up embark, I don't know what it does, but It'll allow me to multikill buffers
(use-package embark
  :ensure t
  :bind (
	 ("C-." . embark-act)
	 ("M-." . embark-dwin)
	 ("C-h B" . embark-bindings))
  :init
  ;; Optionally replace the key help with a completing-read interface
  (setq prefix-help-command #'embark-prefix-help-command))

;; Consult users will also want the embark-consult package.
(use-package embark-consult
  :ensure t) ; only need to install it, embark loads it after consult if found

;; Setting up 'toc-org', which auto insert a table of contents based on how you've configured ':TOC:' property.
(use-package toc-org
  :ensure t
  :hook (org-mode . toc-org-mode)
  :config
  (setq toc-org-max-depth 2))
