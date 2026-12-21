-- Shared /whatcraft router. Identical in every WhatCraft module addon; the first one loaded wins.
WhatCraft = WhatCraft or {}

if not WhatCraft.Dispatch then
  local D = { modules = {}, order = {} }
  WhatCraft.Dispatch = D

  function D.Route(line)
    line = tostring(line or ""):match("^%s*(.-)%s*$")
    local name, rest = line:match("^(%S+)%s*(.*)$")
    if not name then return nil, "" end
    return name:lower(), rest
  end

  function D.Register(name, handler)
    if not D.modules[name] then D.order[#D.order + 1] = name end
    D.modules[name] = handler
  end

  function D.List()
    local out = {}
    for i, n in ipairs(D.order) do out[i] = n end
    table.sort(out)
    return out
  end

  function D.Handle(line)
    local name, rest = D.Route(line)
    local handler = name and D.modules[name]
    if not handler then return false end
    handler(rest)
    return true
  end

  function D.Install()
    if D.installed or not SlashCmdList then return end
    D.installed = true
    SLASH_WHATCRAFT1 = (WhatCraft.Config and WhatCraft.Config.SLASH_COMMAND) or "/whatcraft"
    SlashCmdList["WHATCRAFT"] = function(msg)
      if not D.Handle(msg) then
        local text = WhatCraft.T and WhatCraft:T("MODULES", table.concat(D.List(), ", ")) or table.concat(D.List(), ", ")
        DEFAULT_CHAT_FRAME:AddMessage((WhatCraft.L and WhatCraft.L.PREFIX or "WhatCraft") .. " " .. text)
      end
    end
  end
end
