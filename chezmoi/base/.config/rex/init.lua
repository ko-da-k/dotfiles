-- Rex config migrated from Herdr and Ghostty.

-- Herdr (~/.config/herdr/config.toml), prefix ctrl+b
rex.bind("ctrl+b>shift+0", "session.next")     -- :7 next_workspace = "prefix+)"
rex.bind("ctrl+b>shift+9", "session.previous") -- :9 previous_workspace = "prefix+("

-- ctrl+b now starts a sequence; press it twice to send ctrl+b to the program.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })
