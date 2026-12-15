# remember-pane.yazi

A drop-in replacement for [`toggle-pane`](https://github.com/yazi-rs/plugins/tree/main/toggle-pane.yazi)
that **remembers which panes you hid**. Hide the parent pane, quit yazi, and it is still hidden
the next time you open it, until you toggle it back.

![remember-pane demo: Ctrl+B hides the parent pane, and it stays hidden after quitting and restarting yazi](demo/demo.gif)

- Same actions as `toggle-pane`: `min-parent`, `min-current`, `min-preview`, `max-parent`, `max-current`, `max-preview`, plus `reset`
- Hidden panes are saved to a small state file; maximised panes are not saved unless you ask (see `persist_max`)
- Works against your own `[mgr] ratio`, so nothing you set in `yazi.toml` is lost
- Several yazi windows share the same state: the last toggle wins
- Keeps pane widths you set by dragging the borders with the mouse

Requires yazi 26.8.15 or newer.

## Installation

```sh
ya pkg add BrettKinny/remember-pane
```

## Setup

Add this to your `~/.config/yazi/init.lua`. It restores the saved layout at startup:

```lua
require("remember-pane"):setup()
```

Options:

```lua
require("remember-pane"):setup {
	persist_max = true,             -- also remember a maximised pane (default: false)
	path = "/somewhere/else/state", -- state file (default below)
}
```

The state file defaults to `$XDG_STATE_HOME/yazi/remember-pane` (`~/.local/state/yazi/remember-pane`),
or `%APPDATA%\yazi\state\remember-pane` on Windows.

## Keymap

Add to your `~/.config/yazi/keymap.toml`, replacing any `toggle-pane` binds:

```toml
[[mgr.prepend_keymap]]
on = "<C-b>"
run = "plugin remember-pane min-parent"
desc = "Hide or show the parent pane"

[[mgr.prepend_keymap]]
on = "T"
run = "plugin remember-pane max-preview"
desc = "Maximise or restore the preview"

[[mgr.prepend_keymap]]
on = "<A-0>"
run = "plugin remember-pane reset"
desc = "Show all panes"
```

## Notes

- Don't set a pane to `0` in your `[mgr] ratio`: that is the size a pane comes back to, so it couldn't be shown again.
- Use `remember-pane` instead of `toggle-pane`, not alongside it. Each keeps its own idea of the layout.

## License

MIT
