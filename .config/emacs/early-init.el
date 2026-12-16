;;; early-init.el -*- lexical-binding: t -*-

;; Disable UI elements before the first frame is drawn (avoids flicker)
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)

;; Optional: set the font on the initial frame
(push '(font . "Maple Mono NF-13") default-frame-alist)

;; Don't resize the frame when the font/UI changes (avoids startup flicker)
(setq frame-inhibit-implied-resize t)
