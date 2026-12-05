-- Rex configuration, ported from Ghostty (~/.config/ghostty) and herdr
-- (~/.config/herdr/config.toml). Rex replaces both: it is the terminal and the
-- multiplexer, so herdr's workspaces, tabs and panes map to Rex sessions, tabs
-- and panes.
--
-- Appearance (font, theme, padding, cursor, Option key) is not set here. Rex
-- keeps those in the app's Settings; init.lua only handles keys and actions.
--
-- Apply changes with `rex config reload`. Check them with `rex config check`
-- and `rex keymap`.

local HOME = os.getenv("HOME")

-- ---------------------------------------------------------------------------
-- Actions
-- ---------------------------------------------------------------------------

-- Ghostty's `working-directory = ~/code`: new sessions start in ~/code.
rex.action({
    name = "new_code_session",
    title = "New Session in ~/code",
    category = "Session",
    run = function()
        local created, err = rex.call("session.create", {
            initial_windows = {
                {
                    layout = rex.layout.block({
                        flavor = "com.superlogical.terminal.shell",
                        options = { cwd = HOME .. "/code" },
                    }),
                },
            },
        })
        if not created then
            error(err)
        end
        rex.client.queue("session.select", { session_id = created.session_id })
    end,
})

-- ---------------------------------------------------------------------------
-- Ghostty keybindings
-- ---------------------------------------------------------------------------

rex.bind("cmd+shift+t", "client.tab.rename")
rex.bind("cmd+n", "new_code_session")

rex.bind("ctrl+shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+shift+-", "pane.split", { direction = "down" })

rex.bind("ctrl+shift+h", "pane.focus", { direction = "left" })
rex.bind("ctrl+shift+j", "pane.focus", { direction = "down" })
rex.bind("ctrl+shift+k", "pane.focus", { direction = "up" })
rex.bind("ctrl+shift+l", "pane.focus", { direction = "right" })
