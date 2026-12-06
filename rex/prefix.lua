local PREFIX = "ctrl+s"

local function prefix(key, action, args)
    rex.bind(PREFIX .. ">" .. key, action, args)
end

prefix("w", "session.rename")
prefix("t", "client.tab.rename")
prefix("b", "client.tab_style.toggle")
