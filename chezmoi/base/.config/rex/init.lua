-- Rex config migrated from Herdr and Ghostty.

-- Herdr (~/.config/herdr/config.toml), prefix ctrl+b
rex.bind("ctrl+b>shift+0", "session.next")     -- :7 next_workspace = "prefix+)"
rex.bind("ctrl+b>shift+9", "session.previous") -- :9 previous_workspace = "prefix+("

-- tmux-style prefix keys
rex.bind("ctrl+b>shift+4", "session.rename")                       -- prefix+$
rex.bind("ctrl+b>h", "pane.focus", { direction = "left" })         -- focus the pane to the left
rex.bind("ctrl+b>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+b>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+b>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+b>shift+h", "pane.move", { direction = "left" })    -- swap with the pane to the left
rex.bind("ctrl+b>shift+j", "pane.move", { direction = "down" })
rex.bind("ctrl+b>shift+k", "pane.move", { direction = "up" })
rex.bind("ctrl+b>shift+l", "pane.move", { direction = "right" })
rex.bind("ctrl+b>shift+1", "pane.move_to_new_tab")                 -- prefix+! (break-pane)

-- ctrl+b now starts a sequence; press it twice to send ctrl+b to the program.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })
