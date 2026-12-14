;;; init.el --- My Emacs configuration -*- lexical-binding: t; -*-

;; Load all custom config in custom.el, creating the file if missing
(setq custom-file (locate-user-emacs-file "custom.el"))
(load custom-file t)

;; Setting up melpa package manager
;; I've posted reddit post regarding this, so got the solution from there
;; LINK: https://www.reddit.com/r/emacs/comments/1yjlike/how_to_set_melpa_packages_priority_to_last/
(setopt package-archives
        '(("gnu" . "https://elpa.gnu.org/packages/")
          ("nongnu" . "https://elpa.nongnu.org/nongnu/")
          ("melpa-stable" . "https://stable.melpa.org/packages/")))

;; Setting melpa package priority to last
(setopt package-archive-priorities '(("gnu" . 30) ("nongnu" . 20) ("melpa-stable" . 10)))

;; Setting up my name and email address
(setq user-full-name "Harsh Vyapari")
(setq user-mail-address "harshvy5094@proton.me")

;; I don't like tooltip bar, so searched on a video about that
(tool-bar-mode -1)
(tooltip-mode -1)

;; Toggle recent file tracking in emacs
(recentf-mode 1)

;; Auto disabling scroll mode
(scroll-bar-mode -1)
(menu-bar-mode -1) ;; I'm gonna disable menu bar in the future, currently it's very useful for me.

;; My eyes were hurting so I enabled wombat as my default theme, gonna change this theme into gruvbox in the future
(load-theme 'wombat t)

;; Setting my favorite fonts
(set-face-attribute 'default nil :font "Maple Mono NF" :height 120)
(set-face-attribute 'font-lock-comment-face nil :slant 'italic)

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
;; LINK: https://youtu.be/btAOBkcLEkg?si=fenCIWRIZdSprTtC&t=3441
(use-package vertico
  :ensure t
  :config
  (vertico-mode 1))

;; Installing marginalia, a package to display more information in vertico
;; LINK: https://youtu.be/btAOBkcLEkg?si=VcxHponWelcLTYPS&t=4214
(use-package marginalia
  :ensure t
  :config
  (marginalia-mode 1))

;; Installing savehist (builtin package), a plugin to save your M-x recent history
;; LINK: https://youtu.be/btAOBkcLEkg?si=9XHStjPtlM2VN5OF&t=4557
(use-package savehist
  :ensure nil
  :config
  (savehist-mode 1))

;; Installing orderless, a plugin which allows me to randomly select from M-x
;; LINK: https://youtu.be/btAOBkcLEkg?si=MLkFiov9fPxd7rFi&t=4695
(use-package orderless
  :ensure t
  :config
  (setq completion-styles '(orderless basic))
  (setq completion-category-defaults nil))

;; Installing delsel (builtin package)
;; LINK: https://youtu.be/btAOBkcLEkg?si=zt0_FItC40ddLT0F&t=6296
(use-package delsel
  :ensure nil
  :config
  (delete-selection-mode 1))

;; Enable magit, an emacs version of lazygit but way much better
(use-package magit
  :ensure t)

;; Enable corfu with emacs completion-preview-mode, this is match made in heaven
(use-package corfu
  :ensure t
  :custom
  (corfu-auto t)
  (corfu-cycle t)
  :init
  (global-corfu-mode)
  (corfu-popupinfo-mode))

;; Install helpful, A better help buffer, got this suggestion from reddit
(use-package helpful
  :ensure t)

;; Installing consult, a powerful search tool, which I desparately need
;; Link: https://protesilaos.com/codelog/2024-02-17-emacs-modern-minibuffer-packages/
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
	 ("M-s M-t" . consult-themes)))

;;; init.el ends here
