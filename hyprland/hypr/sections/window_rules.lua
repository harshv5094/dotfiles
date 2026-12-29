-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

---------------------------------------------------------------------------
-- 1. Global behaviour and fixes
---------------------------------------------------------------------------

-- Ignore maximize requests from all apps. You'll probably like this.
local suppressMaximizeRule = hl.window_rule({
	name = "suppress-maximize-events",
	match = { class = ".*" },

	suppress_event = "maximize",
})
suppressMaximizeRule:set_enabled(true)

-- Fix some dragging issues with XWayland
hl.window_rule({
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},

	no_focus = true,
})

---------------------------------------------------------------------------
-- 2. Floating apps and terminals
---------------------------------------------------------------------------

-- Float center for small applications
hl.window_rule({
	name = "float_menu",
	match = {
		class = "^(nwg-look|timeshift-gtk|com.github.hluk.copyq|org.pulseaudio.pavucontrol|net.davidotek.pupgui2|xarchiver|hyprland-share-picker)$",
	},

	float = true,
	center = true,
	animation = "popin",
})

-- Kitty terminal float
hl.window_rule({
	name = "kitty_float",
	match = {
		class = "^(kitty)$",
		title = "^(float)$",
	},

	float = true,
	center = true,
	size = { 900, 700 },
	animation = "popin",
})

-- Hyprland-run launcher position
hl.window_rule({
	name = "move-hyprland-run",
	match = { class = "hyprland-run" },

	move = "20 monitor_h-120",
	float = true,
})

---------------------------------------------------------------------------
-- 3. GNOME apps
-- Order matters: the tiling exception must stay AFTER the float rule.
---------------------------------------------------------------------------

-- Float center for all GNOME apps
hl.window_rule({
	name = "float_popup_for_gnome",
	match = {
		class = "^(.*org.gnome.*)$",
	},

	float = true,
	center = true,
	animation = "popin",
})

-- Exceptions: tile Evince and Nautilus
hl.window_rule({
	name = "float_exception_for_gnome",
	match = {
		class = "^(org.gnome.Evince|org.gnome.Nautilus)$",
	},

	tile = true,
})

---------------------------------------------------------------------------
-- 4. File dialogs
---------------------------------------------------------------------------

-- XDG desktop portal dialogs (e.g. Firefox save/open file chooser)
hl.window_rule({
	name = "xdg_desktop_portal_dialogs",
	match = {
		class = "^(xdg-desktop-portal-gtk)$",
	},

	float = true,
	center = true,
	size = { 900, 600 },
	animation = "popin",
})

-- Chromium popup dialogs
hl.window_rule({
	name = "chromium_popup_dialogues",
	match = {
		class = "^(chromium)$",
		title = "^(Open|Save) File",
	},

	float = true,
	center = true,
	animation = "popin",
})

-- Thunar popup dialogs
hl.window_rule({
	name = "thunar_popup_dialogues",
	match = {
		class = "^(thunar|Thunar)$",
		title = "^(.*(File|Rename).*)$",
	},

	float = true,
	center = true,
	animation = "popin",
})

-- VLC file popups
hl.window_rule({
	name = "vlc_file_popups",
	match = {
		class = "^(vlc|VLC|Vlc)$",
		title = "^(.*(Open|open).*)$",
	},

	float = true,
	center = true,
	animation = "popin",
})

---------------------------------------------------------------------------
-- 5. App-specific windows
---------------------------------------------------------------------------

-- Firefox library window
hl.window_rule({
	name = "firefox_library_center_window",
	match = {
		class = "firefox",
		title = "Library",
	},

	float = true,
	center = true,
	size = { 900, 600 },
	animation = "popin",
})

-- Obsidian settings window
hl.window_rule({
	name = "obsidian_settings_center_window",
	match = {
		class = "^(md.obsidian.Obsidian)$",
		title = "^(Settings).*",
	},

	float = true,
	center = true,
	animation = "popin",
})

---------------------------------------------------------------------------
-- 6. Layer rules
---------------------------------------------------------------------------

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
-- 	name = "no-anim-overlay",
-- 	match = { namespace = "^my-overlay$" },
-- 	no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)
