-- POTTASIUM.GG V5 PREMIUM - menu UI
-- Layout: sidebar pages, top tabs, two-column panels.
-- Controls: toggle (optional keybind box / colour swatch), slider, dropdown.
-- Interface only: every control keeps its value and calls your Callback.
-- RightShift hides / shows the window. Plain ASCII on purpose (no Unicode bold).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local THEME = {
    Background = Color3.fromRGB(13, 13, 15),
    Panel = Color3.fromRGB(21, 21, 24),
    Raised = Color3.fromRGB(31, 31, 35),
    Stroke = Color3.fromRGB(38, 38, 44),
    Text = Color3.fromRGB(230, 230, 236),
    Dim = Color3.fromRGB(110, 110, 120),
    Off = Color3.fromRGB(46, 46, 52),
    Knob = Color3.fromRGB(235, 235, 240),
    Accent = Color3.fromRGB(30, 160, 245),
}
local ACCENT_HEX = "#1EA0F5"
local FONT = Enum.Font.Gotham
local FONT_BOLD = Enum.Font.GothamBold

-- Colours a swatch cycles through when clicked.
local SWATCHES = {
    Color3.fromRGB(255, 255, 255),
    Color3.fromRGB(30, 160, 245),
    Color3.fromRGB(255, 80, 80),
    Color3.fromRGB(80, 220, 120),
    Color3.fromRGB(255, 200, 60),
}

---------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------

local function new(class, props, parent)
    local object = Instance.new(class)
    for key, value in pairs(props) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function round(object, radius)
    return new("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end

local function makeLabel(parent, text, size, color, font, align)
    return new("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        TextSize = size,
        TextColor3 = color,
        Font = font,
        TextXAlignment = align or Enum.TextXAlignment.Left,
    }, parent)
end

-- Cancels the running tween on the same object first, so quick clicks never fight.
local running = setmetatable({}, { __mode = "k" })

local function tween(object, seconds, goal)
    local previous = running[object]
    if previous then
        previous:Cancel()
    end
    local t = TweenService:Create(object, TweenInfo.new(seconds), goal)
    running[object] = t
    t:Play()
end

local function keyName(key)
    if key == Enum.UserInputType.MouseButton2 then
        return "MB2"
    end
    if key == Enum.UserInputType.MouseButton3 then
        return "MB3"
    end
    return key.Name
end

---------------------------------------------------------------------
-- library
---------------------------------------------------------------------

local Library = {}

function Library.CreateWindow(config)
    config = config or {}
    local brand = config.Name or "pottasium"
    local suffix = config.Suffix or ".gg"
    local toggleKey = config.ToggleKey or Enum.KeyCode.RightShift

    local existing = playerGui:FindFirstChild("PottasiumGG")
    if existing then
        existing:Destroy()
    end

    local window = {}
    local pages = {}
    local binds = {}
    local connections = {}
    local capturing = nil
    local openPopup = nil
    local order = 0

    local function nextOrder()
        order = order + 1
        return order
    end

    local function closePopup()
        if openPopup then
            openPopup:Destroy()
            openPopup = nil
        end
    end

    -- window frame ---------------------------------------------------
    local gui = new("ScreenGui", {
        Name = "PottasiumGG",
        ResetOnSpawn = false,
        DisplayOrder = 10,
    }, playerGui)

    local main = new("Frame", {
        Name = "Main",
        Size = UDim2.new(0, 560, 0, 400),
        Position = UDim2.new(0.5, -280, 0.5, -200),
        BackgroundColor3 = THEME.Background,
        BorderSizePixel = 0,
    }, gui)
    round(main, 8)
    new("UIStroke", { Color = THEME.Stroke, Thickness = 1 }, main)

    -- created first so the tabs and buttons sit on top of it
    local dragArea = new("Frame", {
        Name = "DragArea",
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundTransparency = 1,
    }, main)

    local title = makeLabel(
        main,
        '<u><font color="' .. ACCENT_HEX .. '">' .. brand .. "</font></u>" .. suffix,
        18,
        THEME.Text,
        FONT_BOLD
    )
    title.RichText = true
    title.Size = UDim2.new(0, 130, 0, 24)
    title.Position = UDim2.new(0, 14, 0, 10)

    local sidebar = new("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, 126, 1, -84),
        Position = UDim2.new(0, 8, 0, 48),
        BackgroundTransparency = 1,
    }, main)
    new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
    }, sidebar)

    new("Frame", {
        Name = "Divider",
        Size = UDim2.new(0, 1, 1, -84),
        Position = UDim2.new(0, 138, 0, 48),
        BackgroundColor3 = THEME.Stroke,
        BorderSizePixel = 0,
    }, main)

    local tabHolder = new("Frame", {
        Name = "TabHolder",
        Size = UDim2.new(1, -160, 0, 24),
        Position = UDim2.new(0, 148, 0, 10),
        BackgroundTransparency = 1,
    }, main)

    local pageArea = new("Frame", {
        Name = "PageArea",
        Size = UDim2.new(1, -160, 1, -84),
        Position = UDim2.new(0, 148, 0, 48),
        BackgroundTransparency = 1,
    }, main)

    new("Frame", {
        Name = "FooterLine",
        Size = UDim2.new(1, -16, 0, 1),
        Position = UDim2.new(0, 8, 1, -30),
        BackgroundColor3 = THEME.Stroke,
        BorderSizePixel = 0,
    }, main)

    local footerLeft = makeLabel(main, config.FooterLeft or "v5 premium", 10, THEME.Dim, FONT)
    footerLeft.Size = UDim2.new(0.5, -14, 0, 16)
    footerLeft.Position = UDim2.new(0, 14, 1, -24)

    local footerRight = makeLabel(
        main,
        config.FooterRight or ('premium, <font color="' .. ACCENT_HEX .. '">' .. brand .. suffix .. "</font>"),
        10,
        THEME.Dim,
        FONT,
        Enum.TextXAlignment.Right
    )
    footerRight.RichText = true
    footerRight.Size = UDim2.new(0.5, -14, 0, 16)
    footerRight.Position = UDim2.new(0.5, 0, 1, -24)

    -- dragging by the top strip ---------------------------------------
    local dragging = false
    local dragStart = nil
    local startPos = nil

    dragArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    table.insert(connections, UserInputService.InputChanged:Connect(function(input)
        if dragging
            and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end))

    -- keybinds, hide key ------------------------------------------------
    table.insert(connections, UserInputService.InputBegan:Connect(function(input, processed)
        if capturing then
            local key = nil
            if input.UserInputType == Enum.UserInputType.Keyboard
                and input.KeyCode ~= Enum.KeyCode.Unknown then
                key = input.KeyCode
            elseif input.UserInputType == Enum.UserInputType.MouseButton2
                or input.UserInputType == Enum.UserInputType.MouseButton3 then
                key = input.UserInputType
            end
            if key then
                local done = capturing
                capturing = nil
                done(key)
            end
            return
        end

        if processed then
            return
        end

        if input.KeyCode == toggleKey then
            main.Visible = not main.Visible
            closePopup()
            return
        end

        for _, bind in ipairs(binds) do
            if bind.key and (bind.key == input.KeyCode or bind.key == input.UserInputType) then
                bind.fire()
            end
        end
    end))

    gui.Destroying:Connect(function()
        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end
    end)

    -- page / tab selection ---------------------------------------------
    local function styleSidebar(page, selected)
        page.Button.BackgroundTransparency = selected and 0 or 1
        page.Label.TextColor3 = selected and THEME.Text or THEME.Dim
        local tint = selected and THEME.Accent or THEME.Dim
        if page.Icon:IsA("ImageLabel") then
            page.Icon.ImageColor3 = tint
        else
            page.Icon.BackgroundColor3 = tint
        end
    end

    local function selectTab(page, tab)
        closePopup()
        for _, other in ipairs(page.Tabs) do
            other.Frame.Visible = false
            other.Pill.BackgroundTransparency = 1
            other.Pill.TextColor3 = THEME.Dim
        end
        tab.Frame.Visible = true
        tab.Pill.BackgroundTransparency = 0
        tab.Pill.TextColor3 = THEME.Text
        page.Selected = tab
    end

    local function selectPage(page)
        closePopup()
        for _, other in ipairs(pages) do
            other.Body.Visible = false
            other.TabRow.Visible = false
            styleSidebar(other, false)
        end
        page.Body.Visible = true
        page.TabRow.Visible = true
        styleSidebar(page, true)
    end

    -- sidebar header ("game", "settings") ---------------------------------
    function window:AddSection(text)
        local header = makeLabel(sidebar, text, 10, THEME.Dim, FONT)
        header.Size = UDim2.new(1, 0, 0, 22)
        header.LayoutOrder = nextOrder()
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 6),
            PaddingTop = UDim.new(0, 6),
        }, header)
        return header
    end

    -- sidebar item = one page ------------------------------------------------
    -- icon is optional: pass an "rbxassetid://..." string to show an image.
    function window:AddPage(name, icon)
        local page = { Name = name, Tabs = {}, Selected = nil }

        page.Button = new("TextButton", {
            Name = name,
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundColor3 = THEME.Raised,
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Text = "",
            LayoutOrder = nextOrder(),
        }, sidebar)
        round(page.Button, 5)

        if icon then
            page.Icon = new("ImageLabel", {
                Size = UDim2.new(0, 14, 0, 14),
                Position = UDim2.new(0, 10, 0.5, -7),
                BackgroundTransparency = 1,
                Image = icon,
                ImageColor3 = THEME.Dim,
            }, page.Button)
        else
            page.Icon = new("Frame", {
                Size = UDim2.new(0, 8, 0, 8),
                Position = UDim2.new(0, 12, 0.5, -4),
                BackgroundColor3 = THEME.Dim,
                BorderSizePixel = 0,
            }, page.Button)
            round(page.Icon, 2)
        end

        page.Label = makeLabel(page.Button, name, 12, THEME.Dim, FONT)
        page.Label.Size = UDim2.new(1, -36, 1, 0)
        page.Label.Position = UDim2.new(0, 32, 0, 0)

        page.TabRow = new("Frame", {
            Name = name .. "_Tabs",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Visible = false,
        }, tabHolder)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 6),
        }, page.TabRow)

        page.Body = new("Frame", {
            Name = name .. "_Body",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Visible = false,
        }, pageArea)

        page.Button.MouseButton1Click:Connect(function()
            selectPage(page)
        end)

        table.insert(pages, page)
        if #pages == 1 then
            selectPage(page)
        end

        -- top tab ("base", "extra") --------------------------------------------
        function page:AddTab(tabName)
            local tab = { Name = tabName }

            tab.Pill = new("TextButton", {
                Name = tabName,
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = THEME.Raised,
                BackgroundTransparency = 1,
                AutoButtonColor = false,
                Font = FONT_BOLD,
                Text = tabName,
                TextSize = 12,
                TextColor3 = THEME.Dim,
                LayoutOrder = #page.Tabs + 1,
            }, page.TabRow)
            round(tab.Pill, 5)
            new("UIPadding", {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
            }, tab.Pill)

            tab.Frame = new("Frame", {
                Name = tabName .. "_Content",
                Size = UDim2.new(1, 0, 1, 0),
                BackgroundTransparency = 1,
                Visible = false,
            }, page.Body)

            local function makeColumn(xScale, xOffset)
                local scroller = new("ScrollingFrame", {
                    Size = UDim2.new(0.5, -4, 1, 0),
                    Position = UDim2.new(xScale, xOffset, 0, 0),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ScrollBarThickness = 2,
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    CanvasSize = UDim2.new(0, 0, 0, 0),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                }, tab.Frame)
                new("UIListLayout", {
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 8),
                }, scroller)
                return scroller
            end

            tab.Left = makeColumn(0, 0)
            tab.Right = makeColumn(0.5, 4)

            tab.Pill.MouseButton1Click:Connect(function()
                selectTab(page, tab)
            end)

            -- panel = one rounded box (column 1 = left, column 2 = right) ----------
            function tab:AddPanel(columnIndex, titleText)
                local parent = (columnIndex == 2) and tab.Right or tab.Left
                local panel = {}

                local frame = new("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = THEME.Panel,
                    BorderSizePixel = 0,
                    LayoutOrder = nextOrder(),
                }, parent)
                round(frame, 6)
                new("UIPadding", {
                    PaddingTop = UDim.new(0, 8),
                    PaddingBottom = UDim.new(0, 8),
                    PaddingLeft = UDim.new(0, 8),
                    PaddingRight = UDim.new(0, 8),
                }, frame)
                new("UIListLayout", {
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 6),
                }, frame)

                if titleText then
                    local header = new("Frame", {
                        Size = UDim2.new(1, 0, 0, 18),
                        BackgroundTransparency = 1,
                        LayoutOrder = nextOrder(),
                    }, frame)
                    local mark = new("Frame", {
                        Size = UDim2.new(0, 10, 0, 10),
                        Position = UDim2.new(0, 0, 0.5, -5),
                        BackgroundColor3 = THEME.Accent,
                        BorderSizePixel = 0,
                    }, header)
                    round(mark, 2)
                    local headerText = makeLabel(header, titleText, 12, THEME.Text, FONT_BOLD)
                    headerText.Size = UDim2.new(1, -18, 1, 0)
                    headerText.Position = UDim2.new(0, 18, 0, 0)
                end

                local function newRow(height)
                    return new("Frame", {
                        Size = UDim2.new(1, 0, 0, height),
                        BackgroundTransparency = 1,
                        LayoutOrder = nextOrder(),
                    }, frame)
                end

                -- toggle: Name, Default, Keybind (true shows a bind box),
                -- Color (shows a swatch), ColorCallback, Callback(state)
                function panel:AddToggle(opts)
                    opts = opts or {}
                    local value = opts.Default == true
                    local row = newRow(20)

                    local text = makeLabel(row, opts.Name or "toggle", 12, THEME.Text, FONT)

                    local switch = new("TextButton", {
                        Size = UDim2.new(0, 30, 0, 14),
                        Position = UDim2.new(1, -30, 0.5, -7),
                        BackgroundColor3 = value and THEME.Accent or THEME.Off,
                        AutoButtonColor = false,
                        Text = "",
                    }, row)
                    round(switch, 7)

                    local knob = new("Frame", {
                        Size = UDim2.new(0, 10, 0, 10),
                        Position = value and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5),
                        BackgroundColor3 = THEME.Knob,
                        BorderSizePixel = 0,
                    }, switch)
                    round(knob, 5)

                    local control = {}

                    function control:Set(newValue, silent)
                        value = newValue == true
                        tween(switch, 0.12, {
                            BackgroundColor3 = value and THEME.Accent or THEME.Off,
                        })
                        tween(knob, 0.12, {
                            Position = value and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5),
                        })
                        if not silent and opts.Callback then
                            opts.Callback(value)
                        end
                    end

                    function control:Get()
                        return value
                    end

                    switch.MouseButton1Click:Connect(function()
                        control:Set(not value)
                    end)

                    local used = 36 -- room taken on the right: switch + gap

                    if opts.Keybind then
                        local keyBox = new("TextButton", {
                            Size = UDim2.new(0, 34, 0, 14),
                            Position = UDim2.new(1, -(used + 34), 0.5, -7),
                            BackgroundColor3 = THEME.Raised,
                            AutoButtonColor = false,
                            Font = FONT,
                            Text = "...",
                            TextSize = 10,
                            TextColor3 = THEME.Dim,
                        }, row)
                        round(keyBox, 3)
                        used = used + 40

                        local bind = {
                            key = nil,
                            fire = function()
                                control:Set(not value)
                            end,
                        }
                        table.insert(binds, bind)

                        -- click the box, then press a key (Escape clears it)
                        keyBox.MouseButton1Click:Connect(function()
                            keyBox.Text = "..."
                            capturing = function(key)
                                if key == Enum.KeyCode.Escape then
                                    bind.key = nil
                                    keyBox.Text = "..."
                                else
                                    bind.key = key
                                    keyBox.Text = keyName(key)
                                end
                            end
                        end)
                    end

                    if opts.Color then
                        local index = 1
                        local swatch = new("TextButton", {
                            Size = UDim2.new(0, 14, 0, 14),
                            Position = UDim2.new(1, -(used + 14), 0.5, -7),
                            BackgroundColor3 = opts.Color,
                            AutoButtonColor = false,
                            Text = "",
                        }, row)
                        round(swatch, 3)
                        used = used + 20

                        swatch.MouseButton1Click:Connect(function()
                            index = index % #SWATCHES + 1
                            swatch.BackgroundColor3 = SWATCHES[index]
                            if opts.ColorCallback then
                                opts.ColorCallback(SWATCHES[index])
                            end
                        end)
                    end

                    text.Size = UDim2.new(1, -used, 1, 0)
                    return control
                end

                -- slider: Name, Min, Max, Default, Step, Suffix, Callback(value)
                function panel:AddSlider(opts)
                    opts = opts or {}
                    local min = opts.Min or 0
                    local max = opts.Max or 100
                    local step = opts.Step or 1
                    local suffix2 = opts.Suffix or ""
                    local name = opts.Name or "slider"
                    local value = math.clamp(opts.Default or min, min, max)

                    local row = newRow(18)

                    local bar = new("TextButton", {
                        Size = UDim2.new(1, 0, 1, 0),
                        BackgroundColor3 = THEME.Raised,
                        AutoButtonColor = false,
                        Text = "",
                    }, row)
                    round(bar, 4)

                    local fill = new("Frame", {
                        Size = UDim2.new((value - min) / (max - min), 0, 1, 0),
                        BackgroundColor3 = THEME.Accent,
                        BorderSizePixel = 0,
                    }, bar)
                    round(fill, 4)

                    local text = makeLabel(bar, "", 11, THEME.Text, FONT, Enum.TextXAlignment.Center)
                    text.Size = UDim2.new(1, 0, 1, 0)
                    text.ZIndex = 2

                    local control = {}

                    local function render()
                        fill.Size = UDim2.new((value - min) / (max - min), 0, 1, 0)
                        text.Text = name .. " " .. tostring(value) .. suffix2
                    end

                    function control:Set(newValue, silent)
                        local snapped = min + math.floor((newValue - min) / step + 0.5) * step
                        value = math.clamp(snapped, min, max)
                        render()
                        if not silent and opts.Callback then
                            opts.Callback(value)
                        end
                    end

                    function control:Get()
                        return value
                    end

                    local sliding = false

                    local function fromInput(input)
                        local width = bar.AbsoluteSize.X
                        if width > 0 then
                            local alpha = math.clamp((input.Position.X - bar.AbsolutePosition.X) / width, 0, 1)
                            control:Set(min + (max - min) * alpha)
                        end
                    end

                    bar.InputBegan:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.MouseButton1
                            or input.UserInputType == Enum.UserInputType.Touch then
                            sliding = true
                            fromInput(input)
                        end
                    end)

                    table.insert(connections, UserInputService.InputChanged:Connect(function(input)
                        if sliding
                            and (input.UserInputType == Enum.UserInputType.MouseMovement
                                or input.UserInputType == Enum.UserInputType.Touch) then
                            fromInput(input)
                        end
                    end))

                    table.insert(connections, UserInputService.InputEnded:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.MouseButton1
                            or input.UserInputType == Enum.UserInputType.Touch then
                            sliding = false
                        end
                    end))

                    render()
                    return control
                end

                -- dropdown: Name, Options (list of strings), Default, Callback(option)
                function panel:AddDropdown(opts)
                    opts = opts or {}
                    local options = opts.Options or {}
                    local value = opts.Default or options[1] or ""
                    local row = newRow(20)

                    local text = makeLabel(row, opts.Name or "dropdown", 12, THEME.Text, FONT)
                    text.Size = UDim2.new(0.5, 0, 1, 0)

                    local box = new("TextButton", {
                        Size = UDim2.new(0.5, 0, 0, 16),
                        Position = UDim2.new(0.5, 0, 0.5, -8),
                        BackgroundColor3 = THEME.Raised,
                        AutoButtonColor = false,
                        Text = "",
                    }, row)
                    round(box, 3)

                    local valueLabel = makeLabel(box, tostring(value), 11, THEME.Dim, FONT)
                    valueLabel.Size = UDim2.new(1, -22, 1, 0)
                    valueLabel.Position = UDim2.new(0, 6, 0, 0)

                    local arrow = makeLabel(box, "v", 10, THEME.Dim, FONT, Enum.TextXAlignment.Center)
                    arrow.Size = UDim2.new(0, 14, 1, 0)
                    arrow.Position = UDim2.new(1, -16, 0, 0)

                    local control = {}

                    function control:Set(newValue, silent)
                        value = newValue
                        valueLabel.Text = tostring(value)
                        if not silent and opts.Callback then
                            opts.Callback(value)
                        end
                    end

                    function control:Get()
                        return value
                    end

                    local popup = nil

                    box.MouseButton1Click:Connect(function()
                        if popup and openPopup == popup then
                            closePopup()
                            return
                        end
                        closePopup()

                        -- the list lives on the window (not inside the scrolling column),
                        -- so it is never clipped
                        local mainPos = main.AbsolutePosition
                        local boxPos = box.AbsolutePosition
                        popup = new("Frame", {
                            Name = "Popup",
                            Size = UDim2.new(0, box.AbsoluteSize.X, 0, #options * 18 + 4),
                            Position = UDim2.new(
                                0, boxPos.X - mainPos.X,
                                0, boxPos.Y - mainPos.Y + box.AbsoluteSize.Y + 2
                            ),
                            BackgroundColor3 = THEME.Raised,
                            BorderSizePixel = 0,
                            ZIndex = 20,
                        }, main)
                        round(popup, 4)
                        new("UIStroke", { Color = THEME.Stroke, Thickness = 1 }, popup)
                        new("UIPadding", {
                            PaddingTop = UDim.new(0, 2),
                            PaddingBottom = UDim.new(0, 2),
                            PaddingLeft = UDim.new(0, 2),
                            PaddingRight = UDim.new(0, 2),
                        }, popup)
                        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, popup)

                        for index, option in ipairs(options) do
                            local item = new("TextButton", {
                                Size = UDim2.new(1, 0, 0, 18),
                                BackgroundTransparency = 1,
                                AutoButtonColor = false,
                                Font = FONT,
                                Text = tostring(option),
                                TextSize = 11,
                                TextColor3 = (option == value) and THEME.Accent or THEME.Text,
                                LayoutOrder = index,
                            }, popup)
                            item.MouseButton1Click:Connect(function()
                                control:Set(option)
                                closePopup()
                            end)
                        end

                        openPopup = popup
                    end)

                    return control
                end

                return panel
            end

            table.insert(page.Tabs, tab)
            if not page.Selected then
                selectTab(page, tab)
            end
            return tab
        end

        return page
    end

    function window:Destroy()
        gui:Destroy()
    end

    return window
end

---------------------------------------------------------------------
-- your menu (rename anything, add pages / tabs / panels freely)
---------------------------------------------------------------------

local window = Library.CreateWindow({
    Name = "pottasium",
    Suffix = ".gg",
    FooterLeft = "v5 premium",
})

window:AddSection("game")
local mainPage = window:AddPage("main")
local visualsPage = window:AddPage("visuals")
local miscPage = window:AddPage("misc")
local characterPage = window:AddPage("character")
window:AddSection("settings")
local settingsPage = window:AddPage("settings")

-- main > base
local base = mainPage:AddTab("base")
local extra = mainPage:AddTab("extra")

local one = base:AddPanel(1, "module one")
one:AddToggle({
    Name = "enable - module one",
    Keybind = true,
    Callback = function(on)
        print("module one:", on) -- replace with your own code
    end,
})
one:AddToggle({ Name = "show circle", Color = Color3.fromRGB(255, 255, 255) })
one:AddSlider({ Name = "chance", Min = 0, Max = 100, Default = 100, Suffix = "%" })
one:AddSlider({ Name = "radius", Min = 10, Max = 300, Default = 100 })
one:AddDropdown({ Name = "mode", Options = { "option a", "option b", "option c" } })
one:AddDropdown({ Name = "select", Options = { "first", "second", "third" } })

local two = base:AddPanel(2, "module two")
two:AddToggle({ Name = "enable - module two", Keybind = true })
two:AddToggle({ Name = "show circle", Color = Color3.fromRGB(255, 255, 255) })
two:AddSlider({ Name = "rate", Min = 1, Max = 100, Default = 10, Suffix = "ms" })
two:AddToggle({ Name = "enable - module three", Keybind = true })
two:AddDropdown({ Name = "settings", Options = { "default", "custom" } })

local general = base:AddPanel(2, "general")
general:AddToggle({ Name = "ignore list" })

-- main > extra
extra:AddPanel(1, "extra options"):AddToggle({ Name = "placeholder" })

-- the other pages start with one placeholder panel each
local function placeholder(page, panelTitle)
    local tab = page:AddTab("base")
    tab:AddPanel(1, panelTitle):AddToggle({ Name = "placeholder" })
end

placeholder(visualsPage, "visuals")
placeholder(miscPage, "misc")
placeholder(characterPage, "character")
placeholder(settingsPage, "menu")

print("POTTASIUM V5 PREMIUM LOADED")

return window
