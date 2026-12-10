[Русский](README.md) | **English**

# INCY VPN for Omarchy

A bar widget for [Omarchy](https://omarchy.org/) that shows the status of the **INCY** VPN client and lets you quickly open or hide the INCY window from the bar.

> Unofficial community plugin: not affiliated with or endorsed by INCY/incy.ai or the INCY rights holders.

## Features

- Shows VPN state in the bar: connected, disconnected, connecting, or not installed.
- Click the shield icon to open the INCY window; click again to hide it.
- The INCY window is shown as a small floating popup near the bar (pinned across workspaces).
- The plugin only reads status and toggles the window — it **never connects or disconnects** the VPN by itself.

## Requirements

- [Omarchy](https://omarchy.org/) (Hyprland + Omarchy shell)
- [INCY VPN](https://incy.ai/) installed (`/usr/bin/incy`) — a third-party proprietary app, installed separately

## Installation

1. Install the plugin:

```bash
omarchy plugin add https://github.com/FostikPts/omarchy-incy --enable
```

2. Add a window rule to `~/.config/hypr/windows.lua` so the INCY window opens as a compact popup under the bar (without a title bar/buttons):

```lua
-- INCY (VPN client): keep the full app a small floating window near the top
-- instead of a full-screen tiled window. The bar button opens/hides this
-- window through plain `incy` (no connect deep link).
o.window({ class = "^(java-lang-Thread|[iI]ncy)$", title = "^INCY$" }, {
  float = true,
  pin = true,
  size = { 520, 760 },
  move = { "(monitor_w-520-24)", "56" },
  border_size = 1,
  rounding = 12,
  ["hyprbars:no_bar"] = true,
})
```

3. Reload the Hyprland config:

```bash
hyprctl reload
```

After that, add the "INCY" widget to your bar (if it doesn't appear automatically) via Omarchy bar settings.

## How it works

- `bin/incy-status` reads local INCY state (process, `tun_incy` interface, xray process, settings/local DB in read-only mode) and outputs JSON for the widget.
- Clicking the icon checks the current INCY window via `hyprctl clients` and shows/hides it.
- The icon tooltip shows the connection status, server name, and click action.

## Files

- `Panel.qml` — bar widget
- `Model.js` — status parsing and icon/tooltip selection
- `bin/incy-status` — read-only INCY status script (does not change VPN state)
- `i18n/` — UI strings (Russian/English)

## Disclaimer

This is an unofficial community plugin for Omarchy. It is not affiliated with, endorsed by, or connected to INCY, [incy.ai](https://incy.ai/), or the INCY rights holders.

INCY is a third-party proprietary application. The INCY name and brand belong to their respective owner. This repository does not include or distribute INCY code, binaries, or assets; a separately installed INCY client is required.

The plugin only reads local INCY state to display status and toggles the window. It does not connect or disconnect the VPN and does not transmit INCY data.

## License

MIT (applies to this plugin's code only, not to the INCY application)
