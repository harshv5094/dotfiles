;;; init.el --- My Emacs configuration -*- lexical-binding: t; -*-

;; Load all custom config in my-custom.el, creating the file if missing
(let ((custom-file-path (expand-file-name "my-custom.el" user-emacs-directory)))
  (unless (file-exists-p custom-file-path)
    (with-temp-file custom-file-path
      (insert ";;; my-custom.el --- Custom configuration -*- lexical-binding: t; -*-\n\n"
              ";; Add your custom configuration here.\n\n"
              ";;; my-custom.el ends here\n")))
  (load custom-file-path nil t))

;; I don't like tooltip bar, so searched on a video about that
(tool-bar-mode -1)
(tooltip-mode -1)

;; Auto disabling scroll mode
(scroll-bar-mode -1)
;; (menu-bar-mode -1) ;; I'm gonna disable menu bar in the future, currently it's very useful for me.

;; My eyes were hurting so I enabled wombat as my default theme, gonna change this theme into gruvbox in the future
(load-theme 'wombat t)

;; Setting my favorite fonts
(set-face-attribute 'default nil :font "Maple Mono NF" :height 120)
(set-face-attribute 'font-lock-comment-face nil :slant 'italic)

;; Copy on mouse drag
(setq mouse-drag-copy-region t)

;; Disable the startup message
(setq inhibit-startup-message t)

;; Enable relative line number
(setq display-line-number-type 'visual)
(global-display-line-numbers-mode 1)

;; Enable cursor line
(global-hl-line-mode 1)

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
;;; init.el ends here
