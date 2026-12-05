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

local TERMINAL = "com.superlogical.terminal"
local HOME = os.getenv("HOME")

-- ---------------------------------------------------------------------------
-- Actions
-- ---------------------------------------------------------------------------

-- Ghostty's `text:` bindings: type raw bytes into the focused terminal,
-- bypassing the key encoder (so the kitty keyboard protocol never rewrites
-- them).
rex.action({
    name = "type_text",
    title = "Type Text",
    description = "Types raw bytes into the focused terminal.",
    category = "Pane",
    args = { data = "string" },
    run = function(ctx, args)
        local _, err = rex.block.call(TERMINAL, "write", {
            block_id = ctx.block_id,
            data = args.data,
        })
        if err then
            error(err)
        end
    end,
})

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

rex.bind("ctrl+shift+w", "pane.close")

-- ESC CR, so Claude Code / opencode insert a newline instead of submitting.
rex.bind("shift+enter", "type_text", { data = "\27\r" })

-- ^L clears the screen through the shell (keeps scrollback). Replaces Rex's
-- default cmd+k (Change Session), which is on ctrl+s>s below.
rex.bind("cmd+k", "type_text", { data = "\12" })

-- Rename the tab. Replaces Rex's default shift+cmd+t (Undo Close).
rex.bind("cmd+shift+t", "client.tab.rename")

-- cmd+w keeps Rex's default (close the focused pane), which is what Ghostty's
-- cmd+w did through herdr (prefix+x).

-- Ghostty's ctrl+h=text:\x08 is not ported. opencode v2 handles the kitty
-- encoded ctrl+h itself (cli.json input.backspace), in the prompt and in
-- dialogs, and binding ctrl+h here would steal it from Rex's own text fields
-- (renaming a session or tab).

-- ---------------------------------------------------------------------------
-- herdr direct chords
-- ---------------------------------------------------------------------------

rex.bind("ctrl+shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+shift+-", "pane.split", { direction = "down" })

rex.bind("ctrl+shift+h", "pane.focus", { direction = "left" })
rex.bind("ctrl+shift+j", "pane.focus", { direction = "down" })
rex.bind("ctrl+shift+k", "pane.focus", { direction = "up" })
rex.bind("ctrl+shift+l", "pane.focus", { direction = "right" })

for i = 1, 9 do
    rex.bind("ctrl+" .. i, "client.tab.goto", { index = i })
end

-- New session (Ghostty's cmd+n new window started in ~/code).
rex.bind("cmd+n", "new_code_session")

-- ---------------------------------------------------------------------------
-- herdr prefix: ctrl+s
-- ---------------------------------------------------------------------------

local function prefix(key, action, args)
    rex.bind("ctrl+s>" .. key, action, args)
end

-- Press ctrl+s twice to send one to the terminal.
prefix("ctrl+s", "pane.send_key", { key = "ctrl+s" })

-- Panes
prefix("v", "pane.split", { direction = "right" })
prefix("-", "pane.split", { direction = "down" })
prefix("h", "pane.focus", { direction = "left" })
prefix("j", "pane.focus", { direction = "down" })
prefix("k", "pane.focus", { direction = "up" })
prefix("l", "pane.focus", { direction = "right" })
prefix("tab", "pane.focus_next")
prefix("shift+tab", "pane.focus_previous")
prefix("x", "pane.close")
prefix("z", "pane.zoom")
prefix("shift+p", "pane.rename")
prefix("r", "client.mode.enter", { name = "resize" })

-- Tabs
prefix("c", "client.tab.new")
prefix("p", "client.tab.previous")
prefix("shift+t", "client.tab.rename")
prefix("shift+x", "client.tab.close")
for i = 1, 9 do
    prefix(tostring(i), "client.tab.goto", { index = i })
end

-- Sessions (herdr workspaces)
prefix("w", "session.switch")
prefix("s", "session.switch")
prefix("n", "new_code_session")
prefix("shift+w", "session.rename")
prefix("shift+d", "session.close")

-- App
prefix("g", "pane.go_to")
prefix("b", "client.sidebar.toggle")
prefix("shift+s", "client.settings")
prefix("shift+r", "client.config.reload")

-- ---------------------------------------------------------------------------
-- Resize mode (herdr prefix+r): hjkl or arrows, shift for bigger steps
-- ---------------------------------------------------------------------------

rex.mode("resize", { exclusive = true })

local resize_keys = {
    h = "left",
    j = "down",
    k = "up",
    l = "right",
    left = "left",
    down = "down",
    up = "up",
    right = "right",
}
for key, direction in pairs(resize_keys) do
    rex.bind("resize/" .. key, "pane.resize", { direction = direction })
    rex.bind("resize/shift+" .. key, "pane.resize", {
        direction = direction,
        amount = 15,
    })
end
rex.bind("resize/=", "pane.balance")
rex.bind("resize/enter", "client.mode.exit")
