--==================================================================
--  VENICE MODMENU  •  Backrooms (Red Panda Industries)
--  Executor: Xeno  |  Todo en tiempo real
--==================================================================

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService  = game:GetService("HttpService")
local Workspace    = game:GetService("Workspace")

local LP    = Players.LocalPlayer
local Mouse = LP:GetMouse()

local function cam() return Workspace.CurrentCamera end

local WHITE  = Color3.fromRGB(255,255,255)
local GREY   = Color3.fromRGB(130,130,130)
local DIM    = Color3.fromRGB(70,70,70)
local ACCENT = Color3.fromRGB(0,170,255)
local GREEN  = Color3.fromRGB(0,200,110)
local RED    = Color3.fromRGB(220,60,60)
local BLACK  = Color3.fromRGB(0,0,0)

local CFG_FILE = "venice_backrooms_cfg.json"

local DEFAULTS = {
    aimbot = { enabled=false, players=true, monsters=true, fov=16, smooth=6, priority="center" },
    esp    = { enabled=false, players=true, monsters=true, distance=true, tracer=false, box=true,
               playerColor={0,170,255}, monsterColor={220,60,60} },
    noclip=false, infJump=false, tpTool=false, thirdPerson=false, playerTp=false,
    ui = { scale=1 },
    keys = { aimbot="Z", esp="X", noclip="V", infJump="Space", tpTool="T", thirdPerson="F" },
}

local function deepCopy(t)
    local o = {}
    for k, v in pairs(t) do o[k] = type(v) == "table" and deepCopy(v) or v end
    return o
end

local cfg = deepCopy(DEFAULTS)

--==================================================================
--  UTILIDADES
--==================================================================
local function new(class, props)
    local o = Instance.new(class)
    local parent = props.Parent
    props.Parent = nil
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function getPath(t, path)
    local v = t
    for _, k in ipairs(path) do v = v[k] end
    return v
end

local function setPath(t, path, val)
    local v = t
    for i = 1, #path - 1 do v = v[path[i]] end
    v[path[#path]] = val
end

local function pathStr(path) return table.concat(path, ".") end

local controls = {}
local function register(key, fn) controls[key] = fn end
local function syncAll() for _, f in pairs(controls) do pcall(f) end end

local function loadConfig()
    if not (isfile and isfile(CFG_FILE)) then return end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CFG_FILE)) end)
    if not ok or type(data) ~= "table" then return end
    local function merge(dst, src)
        for k, v in pairs(src) do
            if type(v) == "table" and type(dst[k]) == "table" then merge(dst[k], v)
            elseif dst[k] ~= nil and type(dst[k]) == type(v) then dst[k] = v end
        end
    end
    merge(cfg, data)
end

--==================================================================
--  GUI BASE
--==================================================================
local guiParent = (gethui and gethui()) or game:GetService("CoreGui")

local gui = new("ScreenGui", {
    Name = "VeniceBackrooms", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999, Parent = guiParent,
})

local function makeDraggable(frame, handle)
    handle = handle or frame
    local dragging, dragStart, startPos = false, nil, nil
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = i.Position
            startPos = frame.Position
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = i.Position - dragStart
        local vp = cam() and cam().ViewportSize or Vector2.new(1280, 720)
        local nx = math.clamp(startPos.X.Offset + d.X, -frame.AbsoluteSize.X + 60, vp.X - 60)
        local ny = math.clamp(startPos.Y.Offset + d.Y, 0, vp.Y - 40)
        frame.Position = UDim2.new(startPos.X.Scale, nx, startPos.Y.Scale, ny)
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

-- Notificación
local toast = new("TextLabel", {
    Size = UDim2.fromOffset(260, 30), Position = UDim2.new(0.5, -130, 1, -70),
    BackgroundColor3 = BLACK, BackgroundTransparency = 0.15, TextColor3 = WHITE,
    Font = Enum.Font.GothamBold, TextSize = 13, Text = "", Visible = false, Parent = gui,
})
new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = toast })
new("UIStroke", { Color = ACCENT, Thickness = 1, Transparency = 0.4, Parent = toast })

local function notify(text, color)
    toast.Text = text
    toast.TextColor3 = color or WHITE
    toast.Visible = true
    toast.BackgroundTransparency = 0.15
    task.delay(1.8, function()
        TweenService:Create(toast, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
        task.wait(0.45)
        toast.Visible = false
    end)
end

--==================================================================
--  VENTANA PRINCIPAL
--==================================================================
local main = new("Frame", {
    Size = UDim2.fromOffset(322, 500), Position = UDim2.new(0.5, -161, 0.5, -250),
    BackgroundColor3 = BLACK, BackgroundTransparency = 0.06, BorderSizePixel = 0, Parent = gui,
})
new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = main })
new("UIStroke", { Color = Color3.fromRGB(55,55,55), Thickness = 1, Parent = main })

local header = new("Frame", {
    Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromRGB(12,12,12),
    BackgroundTransparency = 0.1, BorderSizePixel = 0, Parent = main,
})
new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = header })

new("TextLabel", {
    Size = UDim2.new(1, -80, 1, 0), Position = UDim2.fromOffset(12, 0),
    BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
    Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = WHITE,
    Text = "VENICE MODMENU", Parent = header,
})
new("TextLabel", {
    Size = UDim2.new(1, -80, 1, 0), Position = UDim2.fromOffset(12, 18),
    BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
    Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = ACCENT,
    Text = "Backrooms • Xeno", Parent = header,
})

makeDraggable(main, header)

--==================================================================
--  BOTÓN FLOTANTE (minimizado)
--==================================================================
local floater = new("TextButton", {
    Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0.5, -23, 0.5, -23),
    BackgroundColor3 = BLACK, Text = "V", TextColor3 = ACCENT,
    Font = Enum.Font.GothamBold, TextSize = 20, AutoButtonColor = false,
    Visible = false, Parent = gui,
})
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = floater })
new("UIStroke", { Color = ACCENT, Thickness = 1.5, Parent = floater })

do
    local drag, start, startPos = false, nil, nil
    floater.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag, start, startPos = true, i.Position, floater.Position
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if not drag then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = i.Position - start
        floater.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        if drag and start and (i.Position - start).Magnitude < 5 then
            main.Visible = true
            floater.Visible = false
        end
        drag = false
    end)
end

local minBtn = new("TextButton", {
    Size = UDim2.fromOffset(28, 22), Position = UDim2.new(1, -36, 0, 9),
    BackgroundColor3 = Color3.fromRGB(30,30,30), Text = "—", TextColor3 = WHITE,
    Font = Enum.Font.GothamBold, TextSize = 14, AutoButtonColor = false, Parent = header,
})
new("UICorner", { CornerRadius = UDim.new(0, 5), Parent = minBtn })
minBtn.MouseButton1Click:Connect(function()
    main.Visible = false
    floater.Visible = true
end)

--==================================================================
--  LISTA Y PIE
--==================================================================
local list = new("ScrollingFrame", {
    Size = UDim2.new(1, -16, 1, -110), Position = UDim2.fromOffset(8, 46),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = main,
})
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

local footer = new("Frame", {
    Size = UDim2.new(1, -16, 0, 56), Position = UDim2.new(0, 8, 1, -62),
    BackgroundTransparency = 1, Parent = main,
})

--==================================================================
--  CONSTRUCTORES DE CONTROLES
--==================================================================
local function buildToggle(parent, text, path, opts)
    opts = opts or {}
    local h = opts.compact and 26 or 44
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Parent = parent,
    })
    new("TextLabel", {
        Size = UDim2.new(1, -128, 0, h), BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham,
        TextSize = opts.compact and 12 or 13, TextColor3 = WHITE, Text = text, Parent = row,
    })

    if opts.key then
        local kb = new("TextButton", {
            Size = UDim2.fromOffset(36, 18), Position = UDim2.new(1, -84, 0.5, -9),
            BackgroundColor3 = Color3.fromRGB(24,24,24), TextColor3 = GREY,
            Font = Enum.Font.GothamBold, TextSize = 11, Text = cfg.keys[opts.key] or "—",
            AutoButtonColor = false, Parent = row,
        })
        new("UICorner", { CornerRadius = UDim.new(0, 4), Parent = kb })
        kb.MouseButton1Click:Connect(function()
            binding = { path = { "keys", opts.key }, button = kb }
            kb.Text = "..."
            kb.TextColor3 = ACCENT
        end)
        register("key:" .. opts.key, function()
            kb.Text = cfg.keys[opts.key] or "—"
            kb.TextColor3 = GREY
        end)
    end

    local sw = new("TextButton", {
        Size = UDim2.fromOffset(34, 18), Position = UDim2.new(1, -38, 0.5, -9),
        BackgroundColor3 = Color3.fromRGB(45,45,45), Text = "", AutoButtonColor = false, Parent = row,
    })
    new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = sw })
    local knob = new("Frame", {
        Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(2, 2),
        BackgroundColor3 = Color3.fromRGB(190,190,190), Parent = sw,
    })
    new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })

    local function apply()
        local on = getPath(cfg, path)
        TweenService:Create(knob, TweenInfo.new(0.12), {
            Position = on and UDim2.fromOffset(18, 2) or UDim2.fromOffset(2, 2),
            BackgroundColor3 = on and WHITE or Color3.fromRGB(190,190,190),
        }):Play()
        TweenService:Create(sw, TweenInfo.new(0.12), {
            BackgroundColor3 = on and ACCENT or Color3.fromRGB(45,45,45),
        }):Play()
    end
    register(pathStr(path), apply)
    apply()

    sw.MouseButton1Click:Connect(function()
        local v = not getPath(cfg, path)
        setPath(cfg, path, v)
        apply()
        if opts.onChange then opts.onChange(v) end
    end)

    if opts.gear then
        local gear = new("TextButton", {
            Size = UDim2.fromOffset(18, 18), Position = UDim2.new(1, -26, 0, 24),
            BackgroundColor3 = Color3.fromRGB(24,24,24), Text = "⚙", TextColor3 = GREY,
            Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, Parent = row,
        })
        new("UICorner", { CornerRadius = UDim.new(0, 4), Parent = gear })
        gear.MouseButton1Click:Connect(function()
            local panel = opts.gear
            panel.Visible = not panel.Visible
            gear.TextColor3 = panel.Visible and ACCENT or GREY
        end)
    end

    return row
end

local function buildSlider(parent, text, min, max, path, onChange)
    local holder = new("Frame", {
        Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = parent,
    })
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham,
        TextSize = 11, TextColor3 = WHITE, Text = text, Parent = holder,
    })
    local track = new("Frame", {
        Size = UDim2.new(1, -6, 0, 10), Position = UDim2.fromOffset(0, 20),
        BackgroundColor3 = Color3.fromRGB(38,38,38), Parent = holder,
    })
    new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
    local fill = new("Frame", {
        Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = ACCENT, Parent = track,
    })
    new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })
    local knob = new("Frame", {
        Size = UDim2.fromOffset(10, 10), Position = UDim2.new(0, -5, 0.5, -5),
        BackgroundColor3 = WHITE, Parent = track,
    })
    new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })

    local function apply()
        local v = getPath(cfg, path)
        local a = math.clamp((v - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(a, 0, 1, 0)
        knob.Position = UDim2.new(a, -5, 0.5, -5)
        lbl.Text = text .. ": " .. tostring(math.floor(v + 0.5))
    end
    register(pathStr(path), apply)
    apply()

    local dragging = false
    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true end
    end)
    UIS.InputChanged:Connect(function(i)
        if not dragging or i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local rel = math.clamp((i.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        setPath(cfg, path, math.floor(min + (max - min) * rel + 0.5))
        apply()
        if onChange then onChange() end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)

    return holder
end

local PALETTE = {
    {0,170,255}, {0,255,150}, {255,220,0}, {255,130,0},
    {255,60,60}, {200,80,255}, {255,255,255}, {0,255,255},
}

local function buildPalette(parent, text, path)
    local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Parent = parent })
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, Text = text, Parent = holder,
    })
    local strip = new("Frame", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 18), BackgroundTransparency = 1, Parent = holder })
    new("UIListLayout", { Padding = UDim.new(0, 4), FillDirection = Enum.FillDirection.Horizontal, Parent = strip })
    for _, c in ipairs(PALETTE) do
        local b = new("TextButton", {
            Size = UDim2.fromOffset(20, 18), BackgroundColor3 = Color3.fromRGB(c[1], c[2], c[3]),
            Text = "", AutoButtonColor = false, Parent = strip,
        })
        new("UICorner", { CornerRadius = UDim.new(0, 3), Parent = b })
        b.MouseButton1Click:Connect(function()
            setPath(cfg, path, { c[1], c[2], c[3] })
        end)
    end
    return holder
end

local function buildPanel(parent)
    local p = new("Frame", {
        Size = UDim2.new(1, -10, 0, 0), Position = UDim2.fromOffset(10, 0),
        BackgroundColor3 = Color3.fromRGB(16,16,16), BackgroundTransparency = 0.1,
        Visible = false, AutomaticSize = Enum.AutomaticSize.Y, Parent = parent,
    })
    new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = p })
    new("UIListLayout", { Padding = UDim.new(0, 3), Parent = p })
    new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = p })
    return p
end

--==================================================================
--  MÓDULOS: AIMBOT
--==================================================================
local aimPanel = buildPanel(list)
buildToggle(list, "Aimbot", { "aimbot", "enabled" }, { key = "aimbot", gear = aimPanel })
do
    buildToggle(aimPanel, "Apuntar a jugadores", { "aimbot", "players" }, { compact = true })
    buildToggle(aimPanel, "Apuntar a monstruos", { "aimbot", "monsters" }, { compact = true })
    buildSlider(aimPanel, "Aim FOV", 1, 60, { "aimbot", "fov" })
    buildSlider(aimPanel, "Aim Smoothness", 1, 20, { "aimbot", "smooth" })

    local prio = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = aimPanel })
    new("TextLabel", { Size = UDim2.new(0.4, 0, 1, 0), BackgroundTransparency = 1, Text = "Prioridad", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Parent = prio })
    local bCenter = new("TextButton", { Size = UDim2.fromOffset(70, 20), Position = UDim2.new(0.45, 0, 0, 3), BackgroundColor3 = Color3.fromRGB(30,30,30), Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = GREY, Text = "Centro", AutoButtonColor = false, Parent = prio })
    local bNear = new("TextButton", { Size = UDim2.fromOffset(70, 20), Position = UDim2.new(0.75, 0, 0, 3), BackgroundColor3 = Color3.fromRGB(30,30,30), Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = GREY, Text = "Cercano", AutoButtonColor = false, Parent = prio })
    new("UICorner", { CornerRadius = UDim.new(0, 4), Parent = bCenter })
    new("UICorner", { CornerRadius = UDim.new(0, 4), Parent = bNear })

    local function refreshPrio()
        bCenter.BackgroundColor3 = cfg.aimbot.priority == "center" and ACCENT or Color3.fromRGB(30,30,30)
        bNear.BackgroundColor3 = cfg.aimbot.priority == "distance" and ACCENT or Color3.fromRGB(30,30,30)
        bCenter.TextColor3 = cfg.aimbot.priority == "center" and BLACK or GREY
        bNear.TextColor3 = cfg.aimbot.priority == "distance" and BLACK or GREY
    end
    register("aimbot.priority", refreshPrio)
    refreshPrio()
    bCenter.MouseButton1Click:Connect(function() cfg.aimbot.priority = "center"; refreshPrio() end)
    bNear.MouseButton1Click:Connect(function() cfg.aimbot.priority = "distance"; refreshPrio() end)
end

--==================================================================
--  MÓDULOS: ESP
--==================================================================
local espPanel = buildPanel(list)
buildToggle(list, "ESP", { "esp", "enabled" }, { key = "esp", gear = espPanel })
do
    buildToggle(espPanel, "Mostrar jugadores", { "esp", "players" }, { compact = true })
    buildToggle(espPanel, "Mostrar monstruos", { "esp", "monsters" }, { compact = true })
    buildToggle(espPanel, "Distancia", { "esp", "distance" }, { compact = true })
    buildToggle(espPanel, "Tracer", { "esp", "tracer" }, { compact = true })
    buildToggle(espPanel, "Caja", { "esp", "box" }, { compact = true })
    buildPalette(espPanel, "Color jugadores", { "esp", "playerColor" })
    buildPalette(espPanel, "Color monstruos", { "esp", "monsterColor" })
end

--==================================================================
--  MÓDULOS: RESTO
--==================================================================
buildToggle(list, "Player TP", { "playerTp" }, {
    onChange = function(v)
        if v then
            plWindow.Visible = true
            refreshPlayerList("")
            searchBox.Text = ""
            showList()
        else
            plWindow.Visible = false
        end
    end,
})
buildToggle(list, "Noclip", { "noclip" }, { key = "noclip" })
buildToggle(list, "Infinite Jump", { "infJump" }, { key = "infJump" })
buildToggle(list, "TP Tool", { "tpTool" }, {
    key = "tpTool",
    onChange = function(v) notify(v and "TP Tool armado: clic en el mapa" or "TP Tool desarmado", ACCENT) end,
})
buildToggle(list, "Force Third Person", { "thirdPerson" }, { key = "thirdPerson" })

--==================================================================
--  PIE: GUARDAR / RESET / ESCALA
--==================================================================
do
    local save = new("TextButton", {
        Size = UDim2.fromOffset(96, 24), Position = UDim2.fromOffset(0, 4),
        BackgroundColor3 = Color3.fromRGB(20,45,25), TextColor3 = GREEN,
        Font = Enum.Font.GothamBold, TextSize = 11, Text = "GUARDAR", AutoButtonColor = false, Parent = footer,
    })
    new("UICorner", { CornerRadius = UDim.new(0, 5), Parent = save })
    save.MouseButton1Click:Connect(function()
        local ok = pcall(function() writefile(CFG_FILE, HttpService:JSONEncode(cfg)) end)
        notify(ok and "Configuración guardada" or "Error al guardar", ok and GREEN or RED)
    end)

    local reset = new("TextButton", {
        Size = UDim2.fromOffset(96, 24), Position = UDim2.fromOffset(104, 4),
        BackgroundColor3 = Color3.fromRGB(48,20,20), TextColor3 = RED,
        Font = Enum.Font.GothamBold, TextSize = 11, Text = "RESET", AutoButtonColor = false, Parent = footer,
    })
    new("UICorner", { CornerRadius = UDim.new(0, 5), Parent = reset })
    reset.MouseButton1Click:Connect(function()
        cfg = deepCopy(DEFAULTS)
        syncAll()
        applyScale()
        notify("Configuración restaurada", ACCENT)
    end)

    local scaleSlider = buildSlider(footer, "UI Scale", 60, 160, { "ui", "scale" }, function() applyScale() end)
    scaleSlider.Position = UDim2.fromOffset(0, 32)
    scaleSlider.Size = UDim2.new(1, 0, 0, 24)
end

--==================================================================
--  ESCALA UI
--==================================================================
local uiScale = new("UIScale", { Parent = main })
local scaleFloater = new("UIScale", { Parent = floater })
local plScale = new("UIScale", { Parent = nil })

function applyScale()
    local s = cfg.ui.scale
    uiScale.Scale = s
    scaleFloater.Scale = s
    plScale.Scale = s
end
register("ui.scale", applyScale)

--==================================================================
--  VENTANA PLAYER TP
--==================================================================
local plWindow = new("Frame", {
    Size = UDim2.fromOffset(300, 400), Position = UDim2.new(0.5, 180, 0.5, -200),
    BackgroundColor3 = BLACK, BackgroundTransparency = 0.06, BorderSizePixel = 0,
    Visible = false, Parent = gui,
})
new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = plWindow })
new("UIStroke", { Color = Color3.fromRGB(55,55,55), Thickness = 1, Parent = plWindow })
plScale.Parent = plWindow

local plHeader = new("Frame", {
    Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Color3.fromRGB(12,12,12),
    BackgroundTransparency = 0.1, Parent = plWindow,
})
new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = plHeader })
new("TextLabel", {
    Size = UDim2.new(1, -44, 1, 0), Position = UDim2.fromOffset(12, 0),
    BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
    Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE, Text = "PLAYER TP", Parent = plHeader,
})
local plClose = new("TextButton", {
    Size = UDim2.fromOffset(24, 22), Position = UDim2.new(1, -32, 0, 7),
    BackgroundColor3 = Color3.fromRGB(35,18,18), Text = "X", TextColor3 = RED,
    Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, Parent = plHeader,
})
new("UICorner", { CornerRadius = UDim.new(0, 5), Parent = plClose })
plClose.MouseButton1Click:Connect(function()
    plWindow.Visible = false
    cfg.playerTp = false
    if controls["playerTp"] then controls["playerTp"]() end
end)
makeDraggable(plWindow, plHeader)

local searchBox = new("TextBox", {
    Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 42),
    BackgroundColor3 = Color3.fromRGB(20,20,20), TextColor3 = WHITE,
    PlaceholderText = "Buscar jugador...", PlaceholderColor3 = GREY,
    Font = Enum.Font.Gotham, TextSize = 12, Text = "", ClearTextOnFocus = false, Parent = plWindow,
})
new("UICorner", { CornerRadius = UDim.new(0, 5), Parent = searchBox })
new("UIStroke", { Color = Color3.fromRGB(45,45,45), Thickness = 1, Parent = searchBox })

local listScroll = new("ScrollingFrame", {
    Size = UDim2.new(1, -20, 1, -122), Position = UDim2.fromOffset(10, 76),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = plWindow,
})
new("UIListLayout", { Padding = UDim.new(0, 4), Parent = listScroll })

local detail = new("Frame", {
    Size = UDim2.new(1, -20, 1, -84), Position = UDim2.fromOffset(10, 42),
    BackgroundTransparency = 1, Visible = false, Parent = plWindow,
})
local detailImg = new("ImageLabel", {
    Size = UDim2.fromOffset(140, 140), Position = UDim2.new(0.5, -70, 0, 0),
    BackgroundColor3 = Color3.fromRGB(14,14,14), BorderSizePixel = 0, Parent = detail,
})
new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = detailImg })
new("UIStroke", { Color = Color3.fromRGB(50,50,50), Thickness = 1, Parent = detailImg })
local detailName = new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 148),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13,
    TextColor3 = WHITE, Text = "", Parent = detail,
})

local selectedPlayer = nil

local function showList()
    detail.Visible = false
    searchBox.Visible = true
    listScroll.Visible = true
end

local function showDetail(pl)
    selectedPlayer = pl
    detailName.Text = pl.DisplayName .. " (@" .. pl.Name .. ")"
    detailImg.Image = "rbxthumb://type=Avatar&id=" .. pl.UserId .. "&w=420&h=420"
    searchBox.Visible = false
    listScroll.Visible = false
    detail.Visible = true
end

local function teleportToChar(char, cf)
    if not char then return false end
    if char.PivotTo then char:PivotTo(cf)
    else
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then hrp.CFrame = cf else return false end
    end
    return true
end

local btnTp = new("TextButton", {
    Size = UDim2.new(0.5, -6, 0, 30), Position = UDim2.new(0, 0, 1, -34),
    BackgroundColor3 = Color3.fromRGB(20,55,30), TextColor3 = GREEN,
    Font = Enum.Font.GothamBold, TextSize = 13, Text = "TP", AutoButtonColor = false, Parent = detail,
})
new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = btnTp })
local btnBack = new("TextButton", {
    Size = UDim2.new(0.5, -6, 0, 30), Position = UDim2.new(0.5, 6, 1, -34),
    BackgroundColor3 = Color3.fromRGB(55,20,20), TextColor3 = RED,
    Font = Enum.Font.GothamBold, TextSize = 13, Text = "VOLVER", AutoButtonColor = false, Parent = detail,
})
new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = btnBack })

btnBack.MouseButton1Click:Connect(showList)
btnTp.MouseButton1Click:Connect(function()
    local pl = selectedPlayer
    if not pl or not pl.Parent then return notify("Jugador no válido", RED) end
    local tChar = pl.Character
    local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
    if not tHrp then return notify("El jugador no tiene personaje", RED) end
    local ok = teleportToChar(LP.Character, tHrp.CFrame * CFrame.new(0, 0, 3))
    notify(ok and ("TP a " .. pl.Name) or "No se pudo teletransportar", ok and GREEN or RED)
end)

local function refreshPlayerList(filter)
    for _, c in ipairs(listScroll:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    filter = (filter or ""):lower()
    local players = Players:GetPlayers()
    table.sort(players, function(a, b) return a.Name:lower() < b.Name:lower() end)
    for _, pl in ipairs(players) do
        if pl ~= LP then
            local n = pl.Name:lower()
            local d = (pl.DisplayName or ""):lower()
            if filter == "" or n:find(filter, 1, true) or d:find(filter, 1, true) then
                local row = new("Frame", {
                    Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(16,16,16), Parent = listScroll,
                })
                new("UICorner", { CornerRadius = UDim.new(0, 5), Parent = row })
                new("ImageLabel", {
                    Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(4, 4),
                    BackgroundColor3 = Color3.fromRGB(28,28,28), BorderSizePixel = 0,
                    Image = "rbxthumb://type=AvatarHeadShot&id=" .. pl.UserId .. "&w=150&h=150", Parent = row,
                })
                new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = row:FindFirstChildOfClass("ImageLabel") })
                new("TextLabel", {
                    Size = UDim2.new(1, -48, 1, 0), Position = UDim2.fromOffset(42, 0),
                    BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = WHITE,
                    Text = pl.DisplayName .. "  (@" .. pl.Name .. ")", Parent = row,
                })
                local hit = new("TextButton", {
                    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "",
                    AutoButtonColor = false, Parent = row,
                })
                hit.MouseButton1Click:Connect(function() showDetail(pl) end)
            end
        end
    end
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    refreshPlayerList(searchBox.Text)
end)

task.spawn(function()
    while true do
        task.wait(2)
        if plWindow.Visible and listScroll.Visible then
            refreshPlayerList(searchBox.Text)
        end
    end
end)

--==================================================================
--  LÓGICA: NOCLIP
--==================================================================
RunService.Stepped:Connect(function()
    if not cfg.noclip then return end
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
    end
end)

--==================================================================
--  LÓGICA: INFINITE JUMP
--==================================================================
UIS.JumpRequest:Connect(function()
    if not cfg.infJump then return end
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

--==================================================================
--  LÓGICA: THIRD PERSON
--==================================================================
local origCameraMode = LP.CameraMode
local origMinZoom = LP.CameraMinZoomDistance

task.spawn(function()
    while true do
        task.wait(0.1)
        if cfg.thirdPerson then
            if LP.CameraMode ~= Enum.CameraMode.Classic then LP.CameraMode = Enum.CameraMode.Classic end
            if LP.CameraMinZoomDistance < 8 then LP.CameraMinZoomDistance = 8 end
            if LP.CameraMaxZoomDistance < 24 then LP.CameraMaxZoomDistance = 24 end
        end
    end
end)

LP.CharacterAdded:Connect(function()
    task.wait(0.5)
    if cfg.thirdPerson then LP.CameraMode = Enum.CameraMode.Classic end
end)

--==================================================================
--  LÓGICA: TP TOOL
--==================================================================
UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if not cfg.tpTool then return end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end

    local camera = cam()
    local char = LP.Character
    if not camera or not char then return end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char, camera }

    local ray = Mouse.UnitRay
    local result = Workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
    if not result then return end

    local target = result.Position + Vector3.new(0, 3.2, 0)
    if teleportToChar(char, CFrame.new(target)) then
        notify("Teletransportado", ACCENT)
    end
end)

--==================================================================
--  ESCANEO DE MONSTRUOS
--==================================================================
local monsterCache = {}
local NAME_PATTERNS = {
    "hound", "smiler", "bacteria", "skin", "partygoer", "deathmoth", "moth",
    "wretch", "clump", "entity", "howler", "faceling", "aranea", "jerry", "frown",
}

local function looksLikeMonster(model)
    local n = model.Name:lower()
    for _, pat in ipairs(NAME_PATTERNS) do
        if n:find(pat, 1, true) then return true end
    end
    return false
end

local function resolveRoot(model)
    local hrp = model:FindFirstChild("HumanoidRootPart")
    if hrp then return hrp end
    if model.PrimaryPart then return model.PrimaryPart end
    for _, p in ipairs(model:GetChildren()) do
        if p:IsA("BasePart") then return p end
    end
    return nil
end

local function scanMonsters()
    local camera = cam()
    if not camera then return {} end
    local camPos = camera.CFrame.Position
    local out = {}

    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("Model") and d ~= LP.Character and not Players:GetPlayerFromCharacter(d) then
            if d.Parent and d.Parent ~= camera then
                local hum = d:FindFirstChildOfClass("Humanoid")
                local valid = hum and hum.Health > 0
                if not valid and looksLikeMonster(d) then valid = true end
                if valid then
                    local root = resolveRoot(d)
                    if root and (root.Position - camPos).Magnitude < 600 then
                        local head = d:FindFirstChild("Head") or root
                        table.insert(out, { model = d, root = root, head = head })
                        if #out >= 60 then break end
                    end
                end
            end
        end
    end
    return out
end

task.spawn(function()
    while true do
        local ok, res = pcall(scanMonsters)
        if ok then monsterCache = res end
        task.wait(0.7)
    end
end)

--==================================================================
--  DRAWING / ESP
--==================================================================
local hasDrawing = Drawing ~= nil
local espObjs = {}
local fovCircle

if hasDrawing then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1
    fovCircle.NumSides = 60
    fovCircle.Filled = false
    fovCircle.Color = ACCENT
    fovCircle.Visible = false
end

local function espFor(key)
    local o = espObjs[key]
    if not o then
        o = {}
        o.box = Drawing.new("Square"); o.box.Thickness = 1; o.box.Filled = false
        o.name = Drawing.new("Text"); o.name.Size = 13; o.name.Center = true; o.name.Outline = true; o.name.OutlineColor = BLACK
        o.dist = Drawing.new("Text"); o.dist.Size = 12; o.dist.Center = true; o.dist.Outline = true; o.dist.OutlineColor = BLACK
        o.tracer = Drawing.new("Line"); o.tracer.Thickness = 1
        espObjs[key] = o
    end
    return o
end

local function hideAll(o)
    if not o then return end
    o.box.Visible = false
    o.name.Visible = false
    o.dist.Visible = false
    o.tracer.Visible = false
end

--==================================================================
--  BUCLE ESP
--==================================================================
RunService.RenderStepped:Connect(function()
    local camera = cam()
    if not camera or not hasDrawing then return end

    if fovCircle then
        fovCircle.Visible = cfg.aimbot.enabled
        fovCircle.Position = camera.ViewportSize / 2
        fovCircle.Radius = camera.ViewportSize.Y * (cfg.aimbot.fov / 100) * 0.5
    end

    if not cfg.esp.enabled then
        for _, o in pairs(espObjs) do hideAll(o) end
        return
    end

    local used = {}
    local vp = camera.ViewportSize
    local camPos = camera.CFrame.Position
    local pc = cfg.esp.playerColor
    local mc = cfg.esp.monsterColor
    local playerCol = Color3.fromRGB(pc[1], pc[2], pc[3])
    local monsterCol = Color3.fromRGB(mc[1], mc[2], mc[3])

    local function draw(key, head, root, label, color)
        local headPos = head.Position + Vector3.new(0, head.Size.Y * 0.5 + 0.4, 0)
        local footPos = root.Position - Vector3.new(0, 2.7, 0)

        local hs, onA = camera:WorldToViewportPoint(headPos)
        local fs, onB = camera:WorldToViewportPoint(footPos)
        if not onA or not onB or hs.Z <= 0 then return end

        local height = math.abs(fs.Y - hs.Y)
        if height < 6 then return end
        local width = height * 0.55
        local x = hs.X - width / 2
        local topY = math.min(hs.Y, fs.Y)

        local o = espFor(key)
        used[key] = true
        local dist = (root.Position - camPos).Magnitude

        if cfg.esp.box then
            o.box.Position = Vector2.new(x, topY)
            o.box.Size = Vector2.new(width, height)
            o.box.Color = color
            o.box.Visible = true
        else
            o.box.Visible = false
        end

        o.name.Text = label
        o.name.Position = Vector2.new(hs.X, topY - 16)
        o.name.Color = color
        o.name.Visible = true

        if cfg.esp.distance then
            o.dist.Text = tostring(math.floor(dist)) .. "m"
            o.dist.Position = Vector2.new(hs.X, topY + height + 2)
            o.dist.Color = color
            o.dist.Visible = true
        else
            o.dist.Visible = false
        end

        if cfg.esp.tracer then
            o.tracer.From = Vector2.new(vp.X / 2, vp.Y)
            o.tracer.To = Vector2.new(hs.X, topY + height / 2)
            o.tracer.Color = color
            o.tracer.Visible = true
        else
            o.tracer.Visible = false
        end
    end

    if cfg.esp.players then
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP and pl.Character then
                local char = pl.Character
                local hrp = char:FindFirstChild("HumanoidRootPart")
                local hum = char:FindFirstChildOfClass("Humanoid")
                local head = char:FindFirstChild("Head") or hrp
                if hrp and head and hum and hum.Health > 0 then
                    draw("p_" .. pl.UserId, head, hrp, pl.DisplayName, playerCol)
                end
            end
        end
    end

    if cfg.esp.monsters then
        for _, m in ipairs(monsterCache) do
            if m.model.Parent and m.root.Parent then
                draw(m.model, m.head, m.root, m.model.Name, monsterCol)
            end
        end
    end

    for key, o in pairs(espObjs) do
        if not used[key] then hideAll(o) end
    end
end)

--==================================================================
--  BUCLE AIMBOT
--==================================================================
local function buildCandidates(camera)
    local vp = camera.ViewportSize
    local center = vp / 2
    local radius = vp.Y * (cfg.aimbot.fov / 100) * 0.5
    local camPos = camera.CFrame.Position
    local out = {}

    local function consider(root, kind)
        local sp, onScreen = camera:WorldToViewportPoint(root.Position)
        if not onScreen or sp.Z <= 0 then return end
        local screenDist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
        if screenDist > radius then return end
        table.insert(out, {
            root = root, screen = screenDist,
            dist = (root.Position - camPos).Magnitude, kind = kind,
        })
    end

    if cfg.aimbot.players then
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP and pl.Character then
                local hum = pl.Character:FindFirstChildOfClass("Humanoid")
                local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    consider(pl.Character:FindFirstChild("Head") or hrp, "player")
                end
            end
        end
    end

    if cfg.aimbot.monsters then
        for _, m in ipairs(monsterCache) do
            if m.root.Parent then consider(m.root, "monster") end
        end
    end

    return out
end

RunService:BindToRenderStep("VeniceAim", Enum.RenderPriority.Camera.Value + 1, function(dt)
    if not cfg.aimbot.enabled then return end
    if not cfg.aimbot.players and not cfg.aimbot.monsters then return end

    local camera = cam()
    if not camera then return end

    local list_ = buildCandidates(camera)
    if #list_ == 0 then return end

    local best = list_[1]
    for i = 2, #list_ do
        local c = list_[i]
        if cfg.aimbot.priority == "distance" then
            if c.dist < best.dist then best = c end
        else
            if c.screen < best.screen then best = c end
        end
    end

    local goal = CFrame.new(camera.CFrame.Position, best.root.Position)
    local alpha = 1 - math.exp(-dt * (30 / math.max(cfg.aimbot.smooth, 1)))
    camera.CFrame = camera.CFrame:Lerp(goal, math.clamp(alpha, 0, 1))
end)

--==================================================================
--  KEYBINDS
--==================================================================
local binding = nil
local FEATURES = {
    aimbot = { "aimbot", "enabled" },
    esp = { "esp", "enabled" },
    noclip = { "noclip" },
    infJump = { "infJump" },
    tpTool = { "tpTool" },
    thirdPerson = { "thirdPerson" },
}

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

    if binding then
        cfg.keys[binding.path[2]] = input.KeyCode.Name
        binding.button.Text = input.KeyCode.Name
        binding.button.TextColor3 = GREY
        binding = nil
        return
    end

    for name, path in pairs(FEATURES) do
        local key = cfg.keys[name]
        if key and key ~= "" and input.KeyCode.Name == key then
            local v = not getPath(cfg, path)
            setPath(cfg, path, v)
            if controls[pathStr(path)] then controls[pathStr(path)]() end
            if name == "aimbot" then notify("Aimbot " .. (v and "ON" or "OFF"), v and GREEN or RED) end
            if name == "esp" then notify("ESP " .. (v and "ON" or "OFF"), v and GREEN or RED) end
            if name == "tpTool" then notify(v and "TP Tool armado" or "TP Tool desarmado", ACCENT) end
        end
    end
end)

--==================================================================
--  INICIALIZACIÓN
--==================================================================
loadConfig()
applyScale()
syncAll()

if cfg.playerTp then
    plWindow.Visible = true
    refreshPlayerList("")
end

notify("Venice ModMenu cargado", ACCENT)