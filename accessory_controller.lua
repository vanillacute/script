--// ACCESSORY CONTROLLER
--// MADE BY CNCRAY

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local Player = Players.LocalPlayer

-- stop an older copy of this script if it is still running
if getgenv().RayAccessoryCleanup then
    pcall(getgenv().RayAccessoryCleanup)
end

--// CONFIGURATION

-- add IDs here to keep them permanently
getgenv().Accessories = {
    74891470
}

getgenv().AccessoriesEnabled = true

local HideKey = Enum.KeyCode.L
local WaitingForKey = false
local Dead = false
local Generation = 0
local GuiVisible = true

local Connections = {}
local FadeTween

local function connect(signal, callback)
    local c = signal:Connect(callback)
    table.insert(Connections, c)
    return c
end

--// GUI SETUP

local Parent = gethui and gethui() or CoreGui

local OldGui = Parent:FindFirstChild("RayAccessoryController")
if OldGui then
    OldGui:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "RayAccessoryController"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = Parent

local function addCorner(object, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = object
end

local Main = Instance.new("CanvasGroup")
Main.Name = "Main"
Main.Size = UDim2.new(0, 220, 0, 196)
Main.Position = UDim2.new(0, 35, 0.5, -98)
Main.BackgroundColor3 = Color3.fromRGB(23, 23, 23)
Main.BorderSizePixel = 0
Main.GroupTransparency = 0
Main.Active = true
Main.Parent = ScreenGui
addCorner(Main, 8)

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(65, 65, 65)
Stroke.Thickness = 1
Stroke.Parent = Main

local function createPage(name)
    local page = Instance.new("Frame")
    page.Name = name
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.Parent = Main
    return page
end

local Home = createPage("Home")
local Settings = createPage("Settings")
Settings.Visible = false

--// MOVABLE GUI (drag any dark area)

local Dragging = false
local DragStart
local StartPosition

-- true if the pointer is on a button, text box or list
local function isOnControl(position)
    for _, object in ipairs(Main:GetDescendants()) do
        if object:IsA("TextButton")
        or object:IsA("TextBox")
        or object:IsA("ScrollingFrame") then
            local page = object:FindFirstAncestor("Home")
                or object:FindFirstAncestor("Settings")

            local p, s = object.AbsolutePosition, object.AbsoluteSize

            if page and page.Visible
            and position.X >= p.X and position.X <= p.X + s.X
            and position.Y >= p.Y and position.Y <= p.Y + s.Y then
                return true
            end
        end
    end

    return false
end

connect(Main.InputBegan, function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1
    and input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end

    if isOnControl(input.Position) then return end

    Dragging = true
    DragStart = input.Position
    StartPosition = Main.Position
end)

connect(UserInputService.InputChanged, function(input)
    if Dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then
        local delta = input.Position - DragStart

        Main.Position = UDim2.new(
            StartPosition.X.Scale,
            StartPosition.X.Offset + delta.X,
            StartPosition.Y.Scale,
            StartPosition.Y.Offset + delta.Y
        )
    end
end)

connect(UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        Dragging = false
    end
end)

--// ACCESSORY FUNCTIONS

local function weldParts(part0, part1, c0, c1)
    local weld = Instance.new("Weld")
    weld.Part0 = part0
    weld.Part1 = part1
    weld.C0 = c0
    weld.C1 = c1
    weld.Parent = part1
    return weld
end

-- looks through the body parts only, so any accessory type works
local function findBodyAttachment(character, name)
    for _, part in ipairs(character:GetChildren()) do
        if part:IsA("BasePart") then
            local attachment = part:FindFirstChild(name)

            if attachment and attachment:IsA("Attachment") then
                return attachment
            end
        end
    end
end

local function removeAccessories(character)
    if not character then return end

    for _, accessory in ipairs(character:GetChildren()) do
        if accessory:GetAttribute("ScriptAccessory") == true then
            accessory:Destroy()
        end
    end
end

local function isOutdated(character, token)
    return Dead
        or token ~= Generation
        or not getgenv().AccessoriesEnabled
        or Player.Character ~= character
end

-- each accessory is downloaded once, then copied from here
local Cache = {}

local function getAccessory(accessoryId)
    if not Cache[accessoryId] then
        local success, objects = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(accessoryId))
        end)

        if not success or not objects or not objects[1] then
            warn("Failed to load accessory:", accessoryId)
            return
        end

        Cache[accessoryId] = objects[1]
    end

    return Cache[accessoryId]:Clone()
end

local function addAccessory(accessoryId, character, token)
    local accessory = getAccessory(accessoryId)
    if not accessory then return end

    local handle = accessory:FindFirstChild("Handle")

    -- loading takes a moment, so check nothing changed meanwhile
    if isOutdated(character, token)
    or not accessory:IsA("Accessory")
    or not handle then
        accessory:Destroy()
        return
    end

    accessory:SetAttribute("ScriptAccessory", true)
    handle.CanCollide = false
    handle.Massless = true

    local attachment = handle:FindFirstChildOfClass("Attachment")
    local bodyAttachment = attachment
        and findBodyAttachment(character, attachment.Name)

    local started = os.clock()

    while attachment and not bodyAttachment and os.clock() - started < 5 do
        RunService.Heartbeat:Wait()

        if isOutdated(character, token) then
            accessory:Destroy()
            return
        end

        bodyAttachment = findBodyAttachment(character, attachment.Name)
    end

    if bodyAttachment then
        weldParts(
            bodyAttachment.Parent,
            handle,
            bodyAttachment.CFrame,
            attachment.CFrame
        )
    else
        local head = character:FindFirstChild("Head")

        if attachment or not head then
            accessory:Destroy()
            return
        end

        weldParts(
            head,
            handle,
            CFrame.new(0, 0.5, 0),
            accessory.AttachmentPoint
        )
    end

    accessory.Parent = character
end

local function equipAccessories(character, token)
    if not character or isOutdated(character, token) then return end
    if not character:WaitForChild("Head", 5) then return end

    removeAccessories(character)

    for _, id in ipairs(getgenv().Accessories) do
        if isOutdated(character, token) then return end
        task.spawn(addAccessory, id, character, token)
    end
end

local function refreshAccessories()
    if Dead then return end

    Generation += 1
    removeAccessories(Player.Character)

    if getgenv().AccessoriesEnabled then
        task.spawn(equipAccessories, Player.Character, Generation)
    end
end

--// UI CREATORS

local function createButton(name, text, position, size, color, parent)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = size
    button.Position = position
    button.BackgroundColor3 = color or Color3.fromRGB(48, 48, 48)
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(235, 235, 235)
    button.Font = Enum.Font.GothamMedium
    button.TextSize = 11
    button.AutoButtonColor = true
    button.Parent = parent or Home
    addCorner(button, 5)
    return button
end

local function createLabel(text, position, size, parent)
    local label = Instance.new("TextLabel")
    label.Position = position
    label.Size = size
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(235, 235, 235)
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 10
    label.Parent = parent
    return label
end

--// HOME PAGE

local Status = createLabel(
    "ACCESSORIES: ON",
    UDim2.new(0, 10, 0, 10),
    UDim2.new(1, -20, 0, 18),
    Home
)

local SettingsButton = createButton(
    "SettingsButton",
    "⚙",
    UDim2.new(1, -28, 0, 8),
    UDim2.new(0, 20, 0, 20)
)
SettingsButton.BackgroundTransparency = 1
SettingsButton.TextColor3 = Color3.new(1, 1, 1)
SettingsButton.TextSize = 18

local Toggle = createButton(
    "Toggle",
    "TURN OFF",
    UDim2.new(0, 12, 0, 35),
    UDim2.new(1, -24, 0, 32)
)

local function updateToggle()
    if getgenv().AccessoriesEnabled then
        Toggle.Text = "TURN OFF"
        Status.Text = "ACCESSORIES: ON"
        Status.TextColor3 = Color3.fromRGB(170, 210, 170)
    else
        Toggle.Text = "TURN ON"
        Status.Text = "ACCESSORIES: OFF"
        Status.TextColor3 = Color3.fromRGB(220, 170, 170)
    end
end

connect(Toggle.MouseButton1Click, function()
    getgenv().AccessoriesEnabled = not getgenv().AccessoriesEnabled
    updateToggle()
    refreshAccessories()
end)

local KeyButton = createButton(
    "Keybind",
    "CHANGE KEY: L",
    UDim2.new(0, 12, 0, 77),
    UDim2.new(0.5, -16, 0, 30)
)

local ResetButton = createButton(
    "ResetKey",
    "RESET KEY",
    UDim2.new(0.5, 4, 0, 77),
    UDim2.new(0.5, -16, 0, 30)
)

connect(KeyButton.MouseButton1Click, function()
    WaitingForKey = true
    KeyButton.Text = "PRESS KEY..."
end)

connect(ResetButton.MouseButton1Click, function()
    HideKey = Enum.KeyCode.L
    WaitingForKey = false
    KeyButton.Text = "CHANGE KEY: L"
end)

local KillButton = createButton(
    "Kill",
    "KILL SCRIPT",
    UDim2.new(0, 12, 0, 116),
    UDim2.new(1, -24, 0, 29),
    Color3.fromRGB(65, 35, 35)
)

--// SETTINGS PAGE

createLabel(
    "ACCESSORY IDS",
    UDim2.new(0, 10, 0, 8),
    UDim2.new(1, -20, 0, 18),
    Settings
)

local List = Instance.new("ScrollingFrame")
List.Position = UDim2.new(0, 12, 0, 30)
List.Size = UDim2.new(1, -24, 0, 62)
List.BackgroundColor3 = Color3.fromRGB(32, 32, 32)
List.BorderSizePixel = 0
List.ScrollBarThickness = 3
List.CanvasSize = UDim2.new()
List.AutomaticCanvasSize = Enum.AutomaticSize.Y
List.ScrollingDirection = Enum.ScrollingDirection.Y
List.Parent = Settings
addCorner(List, 5)

local ListLayout = Instance.new("UIListLayout")
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Parent = List

local IdBox = Instance.new("TextBox")
IdBox.Position = UDim2.new(0, 12, 0, 98)
IdBox.Size = UDim2.new(1, -58, 0, 26)
IdBox.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
IdBox.BorderSizePixel = 0
IdBox.Text = ""
IdBox.PlaceholderText = "accessory id"
IdBox.TextColor3 = Color3.fromRGB(235, 235, 235)
IdBox.Font = Enum.Font.Gotham
IdBox.TextSize = 11
IdBox.ClearTextOnFocus = false
IdBox.Parent = Settings
addCorner(IdBox, 5)

local AddButton = createButton(
    "Add", "+",
    UDim2.new(1, -40, 0, 98),
    UDim2.new(0, 28, 0, 26),
    nil, Settings
)
AddButton.TextSize = 18

local DoneButton = createButton(
    "Done", "DONE",
    UDim2.new(0, 12, 0, 129),
    UDim2.new(1, -24, 0, 26),
    nil, Settings
)

local Changed = false

local function refreshList()
    for _, child in ipairs(List:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    for index, id in ipairs(getgenv().Accessories) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 20)
        row.BackgroundTransparency = 1
        row.LayoutOrder = index
        row.Parent = List

        local label = createLabel(
            tostring(id),
            UDim2.new(0, 8, 0, 0),
            UDim2.new(1, -34, 1, 0),
            row
        )
        label.TextXAlignment = Enum.TextXAlignment.Left

        local remove = createButton(
            "Remove", "×",
            UDim2.new(1, -24, 0, 1),
            UDim2.new(0, 18, 0, 18),
            Color3.fromRGB(65, 35, 35), row
        )

        -- not stored in Connections: it dies with the row
        remove.MouseButton1Click:Connect(function()
            table.remove(getgenv().Accessories, index)
            Changed = true
            refreshList()
        end)
    end
end

local function addFromBox()
    local text = IdBox.Text:match("^%s*(%d+)%s*$")
    local id = tonumber(text)

    if not id or id <= 0 then
        IdBox.Text = ""
        IdBox.PlaceholderText = "numbers only"
        return
    end

    IdBox.Text = ""
    IdBox.PlaceholderText = "accessory id"

    if table.find(getgenv().Accessories, id) then
        IdBox.PlaceholderText = "already added"
        return
    end

    table.insert(getgenv().Accessories, id)
    Changed = true
    refreshList()
end

connect(SettingsButton.MouseButton1Click, function()
    WaitingForKey = false
    KeyButton.Text = "CHANGE KEY: " .. HideKey.Name
    refreshList()
    Home.Visible = false
    Settings.Visible = true
end)

connect(AddButton.MouseButton1Click, addFromBox)

connect(IdBox.FocusLost, function(enterPressed)
    if enterPressed then
        addFromBox()
    end
end)

connect(DoneButton.MouseButton1Click, function()
    -- also add an ID that was typed but not added with +
    if IdBox.Text ~= "" then
        addFromBox()
    end

    Settings.Visible = false
    Home.Visible = true

    if Changed then
        Changed = false
        refreshAccessories()
    end
end)

--// SMOOTH GROUP FADE (keybind)

local FadeDuration = 0.25

local function fadeGui(show)
    if FadeTween then
        FadeTween:Cancel()
    end

    GuiVisible = show
    Dragging = false

    if show then
        ScreenGui.Enabled = true
        Main.GroupTransparency = 1
    end

    FadeTween = TweenService:Create(
        Main,
        TweenInfo.new(FadeDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {GroupTransparency = show and 0 or 1}
    )

    local currentTween = FadeTween

    currentTween.Completed:Connect(function()
        if not GuiVisible and FadeTween == currentTween then
            ScreenGui.Enabled = false
        end
    end)

    currentTween:Play()
end

--// FOOTER

-- thin line above the credit
local Divider = Instance.new("Frame")
Divider.Size = UDim2.new(1, -24, 0, 1)
Divider.Position = UDim2.new(0, 12, 1, -36)
Divider.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
Divider.BorderSizePixel = 0
Divider.Parent = Main

local Footer = Instance.new("Frame")
Footer.Size = UDim2.new(1, -10, 0, 30)
Footer.Position = UDim2.new(0, 5, 1, -33)
Footer.BackgroundTransparency = 1
Footer.Parent = Main

local Layout = Instance.new("UIListLayout")
Layout.FillDirection = Enum.FillDirection.Horizontal
Layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
Layout.VerticalAlignment = Enum.VerticalAlignment.Center
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Padding = UDim.new(0, 5)
Layout.Parent = Footer

local MadeBy = createLabel("made by", UDim2.new(), UDim2.new(0, 0, 1, 0), Footer)
MadeBy.AutomaticSize = Enum.AutomaticSize.X
MadeBy.TextColor3 = Color3.fromRGB(165, 165, 165)
MadeBy.Font = Enum.Font.Gotham
MadeBy.TextSize = 11
MadeBy.LayoutOrder = 1

-- nudges "made by" down so it sits level with the bottom of the name
local MadeByPadding = Instance.new("UIPadding")
MadeByPadding.PaddingTop = UDim.new(0, 3)
MadeByPadding.Parent = MadeBy

local Name = createLabel("cncray", UDim2.new(), UDim2.new(0, 0, 1, 0), Footer)
Name.AutomaticSize = Enum.AutomaticSize.X
Name.TextColor3 = Color3.new(1, 1, 1)
Name.Font = Enum.Font.GothamBlack
Name.TextSize = 24
Name.LayoutOrder = 2

--// FLOWING BLACK & WHITE PRISM

local WaveSpeed = 1      -- waves passing per second
local WaveCount = 1.5    -- bright bands across the name
local Dark = Color3.fromRGB(120, 120, 120)
local Light = Color3.new(1, 1, 1)

local Prism = Instance.new("UIGradient")
Prism.Parent = Name

local Phase = 0

-- redraws the colors every frame, so the loop has no jump or restart
connect(RunService.RenderStepped, function(deltaTime)
    if not ScreenGui.Enabled then return end

    Phase = (Phase + deltaTime * WaveSpeed) % 1

    local points = {}

    for i = 0, 16 do
        local x = i / 16
        local wave = 0.5 + 0.5 * math.sin((x * WaveCount - Phase) * math.pi * 2)
        table.insert(points, ColorSequenceKeypoint.new(x, Dark:Lerp(Light, wave)))
    end

    Prism.Color = ColorSequence.new(points)
end)

--// KEYBIND INPUT

connect(UserInputService.InputBegan, function(input, processed)
    if Dead then return end

    if WaitingForKey then
        if input.KeyCode == Enum.KeyCode.Escape then
            WaitingForKey = false
            KeyButton.Text = "CHANGE KEY: " .. HideKey.Name
            return
        end

        if input.KeyCode ~= Enum.KeyCode.Unknown then
            HideKey = input.KeyCode
            KeyButton.Text = "CHANGE KEY: " .. HideKey.Name
            WaitingForKey = false
        end

        return
    end

    if not processed and input.KeyCode == HideKey then
        fadeGui(not GuiVisible)
    end
end)

--// RESPAWN

connect(Player.CharacterAdded, function(character)
    task.spawn(equipAccessories, character, Generation)
end)

-- if the game swaps a body part while the avatar loads, attach again
connect(Player.CharacterAppearanceLoaded, function(character)
    for _, accessory in ipairs(character:GetChildren()) do
        if accessory:GetAttribute("ScriptAccessory") then
            local weld = accessory:FindFirstChild("Weld", true)

            if not weld or not weld.Part0 or weld.Part0.Parent ~= character then
                Generation += 1
                task.spawn(equipAccessories, character, Generation)
                return
            end
        end
    end
end)

--// KILL SCRIPT

local function killScript()
    if Dead then return end

    Dead = true
    Generation += 1

    getgenv().AccessoriesEnabled = false

    if FadeTween then
        FadeTween:Cancel()
    end

    for _, connection in ipairs(Connections) do
        connection:Disconnect()
    end

    removeAccessories(Player.Character)

    ScreenGui:Destroy()

    getgenv().RayAccessoryControllerDead = true
end

connect(KillButton.MouseButton1Click, killScript)
getgenv().RayAccessoryCleanup = killScript

--// INITIALIZE

for _, id in ipairs(getgenv().Accessories) do
    task.spawn(getAccessory, id)
end

updateToggle()

if Player.Character then
    task.spawn(equipAccessories, Player.Character, Generation)
end
