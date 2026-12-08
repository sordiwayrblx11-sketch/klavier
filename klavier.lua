--========================================================
--              MADE BY KLAVIER
-- MONSTER CHAMS | ITEM ESP | ITEM VALUES
-- NOCLIP | WALK SPEED | SAFETY RECOVERY
--========================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

--========================================================
-- CONFIGURATION
--========================================================

local CONFIG = {
    MaxVisibleItems = 40,
    MaxDistance = 350,
    RefreshInterval = 1,
    ScanBatchSize = 150,

    MonsterFill = Color3.fromRGB(255, 0, 0),
    MonsterOutline = Color3.fromRGB(255, 255, 255),

    ItemColor = Color3.fromRGB(0, 255, 120),
    ItemTextColor = Color3.fromRGB(255, 230, 80),
}

local Enabled = {
    MonsterChams = true,
    ItemESP = true,
    ItemValues = true,
    Noclip = false,
}

local COLORS = {
    Background = Color3.fromRGB(13, 13, 17),
    Card = Color3.fromRGB(24, 24, 30),
    CardHover = Color3.fromRGB(33, 33, 41),
    Red = Color3.fromRGB(210, 35, 50),
    White = Color3.fromRGB(245, 245, 245),
    Gray = Color3.fromRGB(145, 145, 155),
    Off = Color3.fromRGB(65, 65, 75),
}

--========================================================
-- GUI HELPERS
--========================================================

local function create(class, parent, properties)
    local object = Instance.new(class)

    for property, value in pairs(properties or {}) do
        object[property] = value
    end

    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", parent, {
        CornerRadius = UDim.new(0, radius or 10)
    })
end

local function addStroke(parent, color, thickness)
    return create("UIStroke", parent, {
        Color = color,
        Thickness = thickness or 1,
        Transparency = 0.2
    })
end

local function tween(object, properties, duration)
    TweenService:Create(
        object,
        TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quad),
        properties
    ):Play()
end

local function normalize(value)
    return string.lower(tostring(value)):gsub("[^%w]", "")
end

local function getCharacterParts()
    local character = Player.Character
    if not character then return nil, nil end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local hrp = character:FindFirstChild("HumanoidRootPart")

    if not humanoid or not hrp then
        return nil, nil
    end

    return character, hrp
end

--========================================================
-- MONSTER CHAMS
--========================================================

local monsterKeywords = {
    "monster", "creature", "entity", "mimic",
    "impostor", "imposter", "shapeshifter",
    "doppelganger", "enemy", "hostile",
    "killer", "beast", "stalker", "chaser"
}

local monsterCandidates = setmetatable({}, {__mode = "k"})
local monsterHighlights = setmetatable({}, {__mode = "k"})

local function hasKeyword(value)
    local name = string.lower(tostring(value))

    for _, word in ipairs(monsterKeywords) do
        if name:find(word, 1, true) then
            return true
        end
    end

    return false
end

local function addMonsterChams(model)
    if not Enabled.MonsterChams then return end
    if not model or not model:IsA("Model") then return end
    if monsterHighlights[model] then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "EntityHubMonsterChams"
    highlight.Adornee = model
    highlight.FillColor = CONFIG.MonsterFill
    highlight.OutlineColor = CONFIG.MonsterOutline
    highlight.FillTransparency = 0.4
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = model

    monsterHighlights[model] = highlight
end

local function inspectMonster(model)
    if not model or not model:IsA("Model") then return end

    local humanoid = model:FindFirstChildWhichIsA("Humanoid", true)
    local marked = hasKeyword(model.Name)

    for _, tag in ipairs(CollectionService:GetTags(model)) do
        if hasKeyword(tag) then
            marked = true
        end
    end

    for name, value in pairs(model:GetAttributes()) do
        if hasKeyword(name) then
            marked = true
        end

        if typeof(value) == "string" and hasKeyword(value) then
            marked = true
        end
    end

    if humanoid or marked then
        monsterCandidates[model] = true
        addMonsterChams(model)
    end
end

local function inspectAncestors(instance)
    local current = instance

    while current and current ~= Workspace do
        if current:IsA("Model") then
            inspectMonster(current)
        end

        current = current.Parent
    end
end

local function setMonsterChams(state)
    Enabled.MonsterChams = state

    if state then
        for model in pairs(monsterCandidates) do
            if model:IsDescendantOf(Workspace) then
                addMonsterChams(model)
            end
        end
    else
        for model, highlight in pairs(monsterHighlights) do
            highlight:Destroy()
            monsterHighlights[model] = nil
        end
    end
end

--========================================================
-- ITEM VALUE DETECTION
--========================================================

local VALUE_KEYS = {
    sellvalue = 1,
    itemvalue = 2,
    worth = 3,
    cashvalue = 4,
    coinvalue = 5,
    value = 6,
    price = 7,
    money = 8,
    cash = 9,
    cost = 10,
    reward = 11,
}

local itemCandidates = {}
local itemVisuals = {}
local watched = setmetatable({}, {__mode = "k"})

local function parseValue(value)
    if typeof(value) == "number" then
        return value
    end

    if typeof(value) == "string" then
        local cleaned = value:gsub(",", "")
        cleaned = cleaned:gsub("[^%d%.%-]", "")
        return tonumber(cleaned)
    end

    return nil
end

local function getRoot(instance)
    if instance:IsA("Model") then
        return instance
    end

    local model = instance:FindFirstAncestorOfClass("Model")
    if model then return model end

    if instance:IsA("BasePart") then
        return instance
    end

    return instance:FindFirstAncestorWhichIsA("BasePart")
end

local function readValue(instance)
    local bestValue
    local bestPriority = math.huge

    local function check(name, value)
        local priority = VALUE_KEYS[normalize(name)]

        if priority then
            local amount = parseValue(value)

            if amount and priority <= bestPriority then
                bestValue = amount
                bestPriority = priority
            end
        end
    end

    if instance:IsA("ValueBase") then
        check(instance.Name, instance.Value)
    end

    for name, value in pairs(instance:GetAttributes()) do
        check(name, value)
    end

    return bestValue, bestPriority
end

local function formatMoney(amount)
    local number = tostring(math.floor(math.abs(amount) + 0.5))

    while true do
        local result, count = number:gsub(
            "^([%d]+)(%d%d%d)",
            "%1,%2"
        )

        number = result
        if count == 0 then break end
    end

    return (amount < 0 and "-$" or "$") .. number
end

local processInstance

local function watchSource(instance)
    if watched[instance] then return end
    watched[instance] = true

    if instance:IsA("ValueBase")
        and VALUE_KEYS[normalize(instance.Name)] then

        instance.Changed:Connect(function()
            processInstance(instance)
        end)
    end

    instance.AttributeChanged:Connect(function(name)
        if VALUE_KEYS[normalize(name)] then
            processInstance(instance)
        end
    end)
end

processInstance = function(instance)
    if not instance or not instance.Parent then return end

    local amount, priority = readValue(instance)
    if amount == nil then return end

    local root = getRoot(instance)
    if not root then return end

    local previous = itemCandidates[root]

    if not previous or priority <= previous.priority then
        itemCandidates[root] = {
            amount = amount,
            priority = priority
        }
    end

    watchSource(instance)
end

--========================================================
-- ITEM VISUALS
--========================================================

local function getAnchor(root)
    if root:IsA("BasePart") then
        return root, root.Size.Y
    end

    if root:IsA("Model") then
        local anchor = root.PrimaryPart
            or root:FindFirstChildWhichIsA("BasePart", true)

        if anchor then
            return anchor, anchor.Size.Y
        end
    end

    return nil, 0
end

local function removeItemVisuals(root)
    local entry = itemVisuals[root]
    if not entry then return end

    if entry.Highlight then entry.Highlight:Destroy() end
    if entry.Billboard then entry.Billboard:Destroy() end

    itemVisuals[root] = nil
end

local function updateItemVisuals(root, amount)
    local anchor, height = getAnchor(root)
    if not anchor then return end

    if not Enabled.ItemESP and not Enabled.ItemValues then
        removeItemVisuals(root)
        return
    end

    local entry = itemVisuals[root]

    if not entry then
        entry = {}
        itemVisuals[root] = entry
    end

    if Enabled.ItemESP then
        if not entry.Highlight then
            local highlight = Instance.new("Highlight")
            highlight.Name = "EntityHubItemESP"
            highlight.Adornee = root
            highlight.FillColor = CONFIG.ItemColor
            highlight.OutlineColor = CONFIG.ItemColor
            highlight.FillTransparency = 0.8
            highlight.OutlineTransparency = 0
            highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            highlight.Parent = root

            entry.Highlight = highlight
        end
    elseif entry.Highlight then
        entry.Highlight:Destroy()
        entry.Highlight = nil
    end

    if Enabled.ItemValues then
        if not entry.Billboard then
            local billboard = Instance.new("BillboardGui")
            billboard.Name = "EntityHubItemValue"
            billboard.Adornee = anchor
            billboard.Size = UDim2.fromOffset(190, 48)
            billboard.AlwaysOnTop = true
            billboard.LightInfluence = 0
            billboard.Parent = PlayerGui

            local label = Instance.new("TextLabel")
            label.Size = UDim2.fromScale(1, 1)
            label.BackgroundTransparency = 1
            label.TextColor3 = CONFIG.ItemTextColor
            label.TextStrokeTransparency = 0
            label.TextStrokeColor3 = Color3.new(0, 0, 0)
            label.Font = Enum.Font.GothamBold
            label.TextScaled = true
            label.TextWrapped = true
            label.Parent = billboard

            entry.Billboard = billboard
            entry.Label = label
        end

        entry.Billboard.Adornee = anchor
        entry.Billboard.StudsOffset = Vector3.new(0, height / 2 + 2, 0)
        entry.Label.Text = root.Name .. "\n" .. formatMoney(amount)
    elseif entry.Billboard then
        entry.Billboard:Destroy()
        entry.Billboard = nil
        entry.Label = nil
    end
end

local function setItemESP(state)
    Enabled.ItemESP = state
end

local function setItemValues(state)
    Enabled.ItemValues = state
end

--========================================================
-- NOCLIP AND FALL RECOVERY
--========================================================

local originalCollision = setmetatable({}, {__mode = "k"})

local SAFETY_PLATFORM_SIZE = Vector3.new(6, 0.2, 6)
local MAX_GROUND_STEP = 2.5
local GROUND_RAY_UP = 3
local GROUND_RAY_DOWN = 13
local FALL_RECOVERY_DISTANCE = 1.5
local SAFE_FOOT_CLEARANCE = 0.1

local safetyPlatform = nil
local supportCharacter = nil
local safetyFloorY = nil

local function getFootLevel(hrp, humanoid)
    return hrp.Position.Y - humanoid.HipHeight - (hrp.Size.Y * 0.5)
end

local function destroySafetySupport()
    if safetyPlatform then
        safetyPlatform:Destroy()
        safetyPlatform = nil
    end

    supportCharacter = nil
    safetyFloorY = nil
end

local function findNearbyGround(character, hrp, humanoid)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {
        character,
        safetyPlatform
    }
    params.IgnoreWater = true

    pcall(function()
        params.RespectCanCollide = true
    end)

    local result = Workspace:Raycast(
        hrp.Position + Vector3.new(0, GROUND_RAY_UP, 0),
        Vector3.new(0, -GROUND_RAY_DOWN, 0),
        params
    )

    if not result then return nil end
    if not result.Instance:IsA("BasePart") then return nil end
    if not result.Instance.CanCollide then return nil end
    if result.Normal.Y < 0.55 then return nil end

    local footLevel = getFootLevel(hrp, humanoid)
    local groundGap = footLevel - result.Position.Y

    if groundGap < -1.5 or groundGap > MAX_GROUND_STEP then
        return nil
    end

    return result.Position.Y
end

local function createSafetySupport(character, hrp, humanoid)
    destroySafetySupport()

    local footLevel = getFootLevel(hrp, humanoid)
    safetyFloorY = findNearbyGround(character, hrp, humanoid) or footLevel

    local platform = Instance.new("Part")
    platform.Name = "EntityHubInvisibleSafetyPlatform"
    platform.Size = SAFETY_PLATFORM_SIZE
    platform.Anchored = true
    platform.CanCollide = false
    platform.CanTouch = false
    platform.CanQuery = false
    platform.Transparency = 1
    platform.CastShadow = false
    platform.TopSurface = Enum.SurfaceType.Smooth
    platform.BottomSurface = Enum.SurfaceType.Smooth

    platform.CFrame = CFrame.new(
        hrp.Position.X,
        safetyFloorY - SAFETY_PLATFORM_SIZE.Y / 2,
        hrp.Position.Z
    )

    platform.Parent = Workspace

    safetyPlatform = platform
    supportCharacter = character
end

local function updateSafetySupport()
    if not Enabled.Noclip then return end

    local character, hrp = getCharacterParts()
    if not character or not hrp then return end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end

    if supportCharacter ~= character
        or not safetyPlatform
        or not safetyPlatform.Parent then

        createSafetySupport(character, hrp, humanoid)
    end

    local nearbyGroundY = findNearbyGround(character, hrp, humanoid)

    if nearbyGroundY and safetyFloorY then
        if math.abs(nearbyGroundY - safetyFloorY) <= MAX_GROUND_STEP then
            safetyFloorY = nearbyGroundY
        end
    end

    if not safetyFloorY then return end

    safetyPlatform.CFrame = CFrame.new(
        hrp.Position.X,
        safetyFloorY - SAFETY_PLATFORM_SIZE.Y / 2,
        hrp.Position.Z
    )

    local footLevel = getFootLevel(hrp, humanoid)

    if footLevel < safetyFloorY - FALL_RECOVERY_DISTANCE then
        local lift = safetyFloorY + SAFE_FOOT_CLEARANCE - footLevel
        local oldCFrame = hrp.CFrame
        local targetPosition = hrp.Position + Vector3.new(0, lift, 0)

        hrp.CFrame = CFrame.new(targetPosition)
            * (oldCFrame - oldCFrame.Position)

        local velocity = hrp.AssemblyLinearVelocity
        hrp.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
    end
end

local function applyNoclipToCharacter()
    local character = Player.Character
    if not character then return end

    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            if originalCollision[part] == nil then
                originalCollision[part] = part.CanCollide
            end

            part.CanCollide = false
        end
    end
end

local function restoreCharacterCollision()
    for part, wasCollidable in pairs(originalCollision) do
        if part and part.Parent then
            part.CanCollide = wasCollidable
        end

        originalCollision[part] = nil
    end
end

local function setNoclip(state)
    Enabled.Noclip = state

    if state then
        local character, hrp = getCharacterParts()
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")

        if character and hrp and humanoid then
            createSafetySupport(character, hrp, humanoid)
            applyNoclipToCharacter()
        end
    else
        destroySafetySupport()
        restoreCharacterCollision()
    end
end

--========================================================
-- WALK SPEED: FAST CONTINUOUS LOOP
--========================================================

local MIN_WALK_SPEED = 16
local MAX_WALK_SPEED = 100
local currentWalkSpeed = 16

local activeSpeedHumanoid = nil
local speedChangedConnection = nil

local function applyWalkSpeed()
    local character = Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    if humanoid and humanoid.WalkSpeed ~= currentWalkSpeed then
        humanoid.WalkSpeed = currentWalkSpeed
    end
end

local function bindSpeedGuard(humanoid)
    if activeSpeedHumanoid == humanoid then
        applyWalkSpeed()
        return
    end

    if speedChangedConnection then
        speedChangedConnection:Disconnect()
        speedChangedConnection = nil
    end

    activeSpeedHumanoid = humanoid

    if not humanoid then return end

    humanoid.WalkSpeed = currentWalkSpeed

    -- Immediately restore the selected speed if another local script changes it.
    speedChangedConnection =
        humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()

            if humanoid.Parent and humanoid.WalkSpeed ~= currentWalkSpeed then
                humanoid.WalkSpeed = currentWalkSpeed
            end
        end)
end

Player.CharacterAdded:Connect(function(character)
    task.defer(function()
        local humanoid = character:WaitForChild("Humanoid", 10)
        local hrp = character:WaitForChild("HumanoidRootPart", 10)

        if humanoid and Player.Character == character then
            bindSpeedGuard(humanoid)
        end

        if Enabled.Noclip and humanoid and hrp
            and Player.Character == character then

            createSafetySupport(character, hrp, humanoid)
            applyNoclipToCharacter()
        end
    end)
end)

if Player.Character then
    task.defer(function()
        local humanoid = Player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            bindSpeedGuard(humanoid)
        end
    end)
end

-- Three frame-based loops keep the chosen value applied.
RunService.Stepped:Connect(function()
    applyWalkSpeed()
end)

RunService.Heartbeat:Connect(function()
    applyWalkSpeed()

    if Enabled.Noclip then
        applyNoclipToCharacter()
        updateSafetySupport()
    end
end)

local SPEED_RENDER_BIND = "EntityHub_WalkSpeedGuard"

pcall(function()
    RunService:UnbindFromRenderStep(SPEED_RENDER_BIND)
end)

RunService:BindToRenderStep(
    SPEED_RENDER_BIND,
    Enum.RenderPriority.Last.Value,
    applyWalkSpeed
)

--========================================================
-- ITEM ESP PERFORMANCE
--========================================================

local function updateVisibleItems()
    local character, hrp = getCharacterParts()
    if not character or not hrp then return end

    local nearby = {}

    for root, data in pairs(itemCandidates) do
        if not root:IsDescendantOf(Workspace) then
            itemCandidates[root] = nil
            removeItemVisuals(root)
        else
            local anchor = getAnchor(root)

            if anchor then
                local distance = (anchor.Position - hrp.Position).Magnitude

                if distance <= CONFIG.MaxDistance then
                    table.insert(nearby, {
                        root = root,
                        distance = distance,
                        amount = data.amount
                    })
                end
            end
        end
    end

    table.sort(nearby, function(a, b)
        return a.distance < b.distance
    end)

    local wanted = {}

    for i = 1, math.min(#nearby, CONFIG.MaxVisibleItems) do
        local item = nearby[i]
        wanted[item.root] = true
        updateItemVisuals(item.root, item.amount)
    end

    for root in pairs(itemVisuals) do
        if not wanted[root] then
            removeItemVisuals(root)
        end
    end
end

--========================================================
-- GUI CREATION
--========================================================

local oldGui = PlayerGui:FindFirstChild("EntityHub")
if oldGui then oldGui:Destroy() end

local ScreenGui = create("ScreenGui", PlayerGui, {
    Name = "EntityHub",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 100
})

local Main = create("Frame", ScreenGui, {
    Name = "Main",
    Size = UDim2.fromOffset(470, 550),
    Position = UDim2.new(0.5, -235, 0.5, -275),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    Visible = false
})

corner(Main, 14)
addStroke(Main, COLORS.Red, 1.5)

create("Frame", Main, {
    Size = UDim2.new(1, -4, 0, 4),
    Position = UDim2.fromOffset(2, 2),
    BackgroundColor3 = COLORS.Red,
    BorderSizePixel = 0
})

local Header = create("Frame", Main, {
    Size = UDim2.new(1, 0, 0, 83),
    BackgroundTransparency = 1,
    Active = true
})

create("TextLabel", Header, {
    Position = UDim2.fromOffset(23, 13),
    Size = UDim2.fromOffset(300, 34),
    BackgroundTransparency = 1,
    Text = "made by klavier",
    TextColor3 = COLORS.White,
    Font = Enum.Font.GothamBlack,
    TextSize = 25,
    TextXAlignment = Enum.TextXAlignment.Left
})

create("TextLabel", Header, {
    Position = UDim2.fromOffset(25, 47),
    Size = UDim2.fromOffset(300, 20),
    BackgroundTransparency = 1,
    Text = "HORROR GAME / ESP SYSTEM",
    TextColor3 = COLORS.Gray,
    Font = Enum.Font.GothamMedium,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left
})

local Close = create("TextButton", Header, {
    Position = UDim2.new(1, -53, 0, 17),
    Size = UDim2.fromOffset(33, 33),
    BackgroundColor3 = COLORS.Card,
    Text = "X",
    TextColor3 = COLORS.White,
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    AutoButtonColor = false
})

corner(Close, 9)

create("TextLabel", Main, {
    Position = UDim2.fromOffset(25, 94),
    Size = UDim2.fromOffset(300, 20),
    BackgroundTransparency = 1,
    Text = "FEATURE CONTROLS",
    TextColor3 = COLORS.Red,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left
})

local Content = create("Frame", Main, {
    Position = UDim2.fromOffset(20, 122),
    Size = UDim2.new(1, -40, 0, 370),
    BackgroundTransparency = 1
})

create("UIListLayout", Content, {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder
})

create("TextLabel", Main, {
    Position = UDim2.fromOffset(23, 520),
    Size = UDim2.new(1, -46, 0, 18),
    BackgroundTransparency = 1,
    Text = "RIGHT SHIFT / SHOW-HIDE MENU",
    TextColor3 = COLORS.Red,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left
})

--========================================================
-- FEATURE TOGGLES
--========================================================

local function updateToggle(button, state)
    button.Text = state and "ON" or "OFF"

    tween(button, {
        BackgroundColor3 = state and COLORS.Red or COLORS.Off
    }, 0.15)
end

local function createToggle(name, key, callback)
    local Row = create("Frame", Content, {
        Size = UDim2.new(1, 0, 0, 50),
        BackgroundColor3 = COLORS.Card,
        BorderSizePixel = 0
    })

    corner(Row, 10)
    addStroke(Row, Color3.fromRGB(48, 48, 58), 1)

    local Indicator = create("Frame", Row, {
        Position = UDim2.fromOffset(0, 8),
        Size = UDim2.fromOffset(3, 34),
        BackgroundColor3 = COLORS.Red,
        BorderSizePixel = 0
    })

    corner(Indicator, 3)

    create("TextLabel", Row, {
        Position = UDim2.fromOffset(17, 0),
        Size = UDim2.fromOffset(260, 50),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = COLORS.White,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center
    })

    local Button = create("TextButton", Row, {
        Position = UDim2.new(1, -83, 0.5, -16),
        Size = UDim2.fromOffset(66, 32),
        BackgroundColor3 = COLORS.Red,
        BorderSizePixel = 0,
        Text = "ON",
        TextColor3 = COLORS.White,
        Font = Enum.Font.GothamBlack,
        TextSize = 11,
        AutoButtonColor = false
    })

    corner(Button, 8)
    updateToggle(Button, Enabled[key])

    Button.MouseButton1Click:Connect(function()
        callback(not Enabled[key])

        local state = Enabled[key]
        updateToggle(Button, state)

        tween(Indicator, {
            BackgroundColor3 = state and COLORS.Red or COLORS.Off
        }, 0.15)
    end)

    Row.MouseEnter:Connect(function()
        tween(Row, {
            BackgroundColor3 = COLORS.CardHover
        }, 0.12)
    end)

    Row.MouseLeave:Connect(function()
        tween(Row, {
            BackgroundColor3 = COLORS.Card
        }, 0.12)
    end)
end

createToggle("Monster Chams", "MonsterChams", setMonsterChams)
createToggle("Item ESP", "ItemESP", setItemESP)
createToggle("Item Values", "ItemValues", setItemValues)
createToggle("Noclip", "Noclip", setNoclip)

--========================================================
-- WALK SPEED SLIDER
--========================================================

local function createSpeedSlider()
    local Row = create("Frame", Content, {
        Size = UDim2.new(1, 0, 0, 76),
        BackgroundColor3 = COLORS.Card,
        BorderSizePixel = 0
    })

    corner(Row, 10)
    addStroke(Row, Color3.fromRGB(48, 48, 58), 1)

    create("TextLabel", Row, {
        Position = UDim2.fromOffset(17, 9),
        Size = UDim2.fromOffset(240, 20),
        BackgroundTransparency = 1,
        Text = "WALK SPEED",
        TextColor3 = COLORS.White,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left
    })

    local ValueLabel = create("TextLabel", Row, {
        Position = UDim2.new(1, -85, 0, 9),
        Size = UDim2.fromOffset(65, 20),
        BackgroundTransparency = 1,
        Text = tostring(currentWalkSpeed) .. "/100",
        TextColor3 = COLORS.Red,
        Font = Enum.Font.GothamBlack,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right
    })

    local Track = create("Frame", Row, {
        Position = UDim2.fromOffset(17, 47),
        Size = UDim2.new(1, -34, 0, 8),
        BackgroundColor3 = COLORS.Off,
        BorderSizePixel = 0,
        Active = true
    })

    corner(Track, 5)

    local Fill = create("Frame", Track, {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = COLORS.Red,
        BorderSizePixel = 0
    })

    corner(Fill, 5)

    local Knob = create("Frame", Track, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = COLORS.White,
        BorderSizePixel = 0,
        Active = false
    })

    corner(Knob, 8)
    addStroke(Knob, COLORS.Red, 2)

    local draggingSpeed = false

    local function updateSliderFromX(screenX)
        local trackWidth = Track.AbsoluteSize.X
        if trackWidth <= 0 then return end

        local alpha = math.clamp(
            (screenX - Track.AbsolutePosition.X) / trackWidth,
            0,
            1
        )

        currentWalkSpeed = math.clamp(
            math.floor(
                MIN_WALK_SPEED
                + alpha * (MAX_WALK_SPEED - MIN_WALK_SPEED)
                + 0.5
            ),
            MIN_WALK_SPEED,
            MAX_WALK_SPEED
        )

        local normalized =
            (currentWalkSpeed - MIN_WALK_SPEED)
            / (MAX_WALK_SPEED - MIN_WALK_SPEED)

        Fill.Size = UDim2.new(normalized, 0, 1, 0)
        Knob.Position = UDim2.new(normalized, 0, 0.5, 0)
        ValueLabel.Text = tostring(currentWalkSpeed) .. "/100"

        applyWalkSpeed()
    end

    local initialAlpha =
        (currentWalkSpeed - MIN_WALK_SPEED)
        / (MAX_WALK_SPEED - MIN_WALK_SPEED)

    Fill.Size = UDim2.new(initialAlpha, 0, 1, 0)
    Knob.Position = UDim2.new(initialAlpha, 0, 0.5, 0)

    Track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            draggingSpeed = true
            updateSliderFromX(input.Position.X)
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if not draggingSpeed then return end

        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then

            updateSliderFromX(input.Position.X)
        end
    end)

    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            draggingSpeed = false
        end
    end)
end

createSpeedSlider()

--========================================================
-- DRAGGABLE WINDOW
--========================================================

local dragging = false
local dragStart
local startPosition

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPosition = Main.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

UIS.InputChanged:Connect(function(input)
    if not dragging then return end

    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

        local delta = input.Position - dragStart

        Main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

--========================================================
-- CURSOR CONTROL
--========================================================

local menuOpen = false
local savedMouseIconEnabled
local savedMouseBehavior

local CURSOR_BIND = "EntityHub_ForceMouseUnlock"

local function forceUnlockCursor()
    if not menuOpen then return end

    UIS.MouseIconEnabled = true
    UIS.MouseBehavior = Enum.MouseBehavior.Default
end

local function setMenuOpen(open)
    if menuOpen == open then return end

    if open then
        savedMouseIconEnabled = UIS.MouseIconEnabled
        savedMouseBehavior = UIS.MouseBehavior

        menuOpen = true
        Main.Visible = true

        forceUnlockCursor()

        RunService:BindToRenderStep(
            CURSOR_BIND,
            Enum.RenderPriority.Last.Value + 1,
            forceUnlockCursor
        )
    else
        menuOpen = false

        RunService:UnbindFromRenderStep(CURSOR_BIND)
        Main.Visible = false

        if savedMouseIconEnabled ~= nil then
            UIS.MouseIconEnabled = savedMouseIconEnabled
        end

        if savedMouseBehavior ~= nil then
            UIS.MouseBehavior = savedMouseBehavior
        end

        savedMouseIconEnabled = nil
        savedMouseBehavior = nil
    end
end

Close.MouseButton1Click:Connect(function()
    setMenuOpen(false)
end)

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end

    if input.KeyCode == Enum.KeyCode.RightShift then
        setMenuOpen(not menuOpen)
    end
end)

--========================================================
-- INITIAL SCAN
--========================================================

local function initialScan()
    local scanned = 0

    for _, instance in ipairs(Workspace:GetDescendants()) do
        processInstance(instance)

        if instance:IsA("Model") then
            inspectMonster(instance)
        end

        scanned += 1

        if scanned % CONFIG.ScanBatchSize == 0 then
            task.wait()
        end
    end

    print("[ENTITY HUB] Initial scan:", scanned)
end

Workspace.DescendantAdded:Connect(function(instance)
    task.defer(function()
        processInstance(instance)
        inspectAncestors(instance)
    end)
end)

Workspace.DescendantRemoving:Connect(function(instance)
    if itemCandidates[instance] then
        itemCandidates[instance] = nil
        removeItemVisuals(instance)
    end
end)

for _, tag in ipairs({
    "Monster",
    "Creature",
    "Entity",
    "Mimic",
    "Enemy",
    "Hostile"
}) do
    CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
        if instance:IsA("Model") then
            inspectMonster(instance)
        else
            inspectAncestors(instance)
        end
    end)
end

--========================================================
-- START
--========================================================

initialScan()
setMenuOpen(true)

task.spawn(function()
    while ScreenGui.Parent do
        updateVisibleItems()
        task.wait(CONFIG.RefreshInterval)
    end
end)

print("======================================")
print("             ENTITY HUB")
print("======================================")
print("MONSTER CHAMS: ON")
print("ITEM ESP: ON")
print("ITEM VALUES: ON")
print("NOCLIP: OFF")
print("WALK SPEED: " .. tostring(currentWalkSpeed) .. "/100")
print("SPEED LOOP: ACTIVE")
print("MENU: RIGHT SHIFT")
print("======================================")
