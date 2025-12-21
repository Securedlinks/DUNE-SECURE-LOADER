--====================================================
-- LOAD SYDE UI
--====================================================
local syde = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/TawainBailey/MyRemake/refs/heads/main/sydes50",
    true
))()

local Window = syde:Init({
    Title = "Sufix",
    SubText = "Forge v2.3.1"
})

--====================================================
-- MOBILE TOGGLE + ANTI AFK + FPS DISPLAY (1s update)
--====================================================
local function CreateMobileToggle()
    local CoreGui = game:GetService("CoreGui")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local VirtualUser = game:GetService("VirtualUser")

    task.wait(1)

    -- Remove existing mobile pill if it exists
    local existingPill = CoreGui:FindFirstChild("VexMobilePill")
    if existingPill then
        existingPill:Destroy()
    end

    -- ScreenGui
    local gui = Instance.new("ScreenGui")
    gui.Name = "VexMobilePill"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999999
    gui.Parent = CoreGui

    _G.mobilePill = gui

    -- Pill container (smaller on right)
    local fullWidth = 260
    local rightSideShrink = 60 -- smaller from right
    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, fullWidth - rightSideShrink, 0, 44) -- 200 width
    pill.Position = UDim2.new(0.5, -130, 0.1, 0) -- left side fixed
    pill.AnchorPoint = Vector2.new(0.5, 0)
    pill.BackgroundColor3 = Color3.fromRGB(20, 20, 22)
    pill.BackgroundTransparency = 0.6
    pill.BorderSizePixel = 0
    pill.Parent = gui

    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(90, 90, 95) -- made outline a bit more grey
stroke.Thickness = 1
stroke.Parent = pill


    -- Icon
    local icon = Instance.new("ImageLabel")
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.new(0, 45, 0, 45)
    icon.Position = UDim2.new(0, 12, 0.5, 1)
    icon.AnchorPoint = Vector2.new(0, 0.5)
    icon.Image = "rbxassetid://125403346405161"
    icon.Parent = pill

    -- Label text (moved closer to left)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.new(0, 55, 0, 0)
    label.Size = UDim2.new(1, -60, 1, 0)
    label.RichText = true
    label.Text = 'Anti-AFK • <font color="rgb(80, 220, 120)">Active</font>'
    label.TextColor3 = Color3.fromRGB(220, 220, 220)
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 15
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = pill

    -- Click layer
    local button = Instance.new("TextButton")
    button.BackgroundTransparency = 1
    button.Size = UDim2.new(1, 0, 1, 0)
    button.Text = ""
    button.Parent = pill

    local Library = CoreGui:FindFirstChild("sydeUILoader")

    -- Toggle UI
    button.MouseButton1Click:Connect(function()
        ToggleUI()
    end)

    -- Dragging
    local dragging, dragStart, startPos = false

    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = pill.Position
        end
    end)

    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            pill.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)

    -- Anti-AFK
    Players.LocalPlayer.Idled:Connect(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
        label.Text = 'Anti-AFK • <font color="rgb(255, 180, 80)">Blocked Kick</font>'
        task.wait(1.2)
        label.Text = 'Anti-AFK • <font color="rgb(80, 220, 120)">Active</font>'
    end)

    -- FPS label (hidden by default)
    local fpsLabel = Instance.new("TextLabel")
    fpsLabel.BackgroundTransparency = 1
    fpsLabel.TextColor3 = Color3.fromRGB(80, 220, 120)
    fpsLabel.Font = Enum.Font.GothamMedium
    fpsLabel.TextSize = 15
    fpsLabel.TextXAlignment = Enum.TextXAlignment.Right
    fpsLabel.AnchorPoint = Vector2.new(1, 0.5)
    fpsLabel.Position = UDim2.new(1, -10, 0.5, 0)
    fpsLabel.Text = ""
    fpsLabel.Visible = false
    fpsLabel.Parent = pill

    -- Hover effect (expand right and show FPS)
    local function AddHoverEffect(target)
        local hoverTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local leaveTweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        
        local originalWidth = target.Size.X.Offset
        local hoverWidth = originalWidth + 60 -- expand right for FPS

        target.MouseEnter:Connect(function()
            TweenService:Create(target, hoverTweenInfo, {
                Size = UDim2.new(target.Size.X.Scale, hoverWidth, target.Size.Y.Scale, target.Size.Y.Offset)
            }):Play()
            fpsLabel.Visible = true
        end)
        
        target.MouseLeave:Connect(function()
            TweenService:Create(target, leaveTweenInfo, {
                Size = UDim2.new(target.Size.X.Scale, originalWidth, target.Size.Y.Scale, target.Size.Y.Offset)
            }):Play()
            fpsLabel.Visible = false
        end)
    end

    AddHoverEffect(pill)

    -- Update FPS every 1 second
    local lastTime = tick()
    local frameCount = 0
    RunService.RenderStepped:Connect(function()
        if fpsLabel.Visible then
            frameCount = frameCount + 1
            local now = tick()
            if now - lastTime >= 0.5 then
                local fps = math.floor(frameCount / (now - lastTime))
                fpsLabel.Text = fps .. " FPS"
                lastTime = now
                frameCount = 0
            end
        else
            lastTime = tick()
            frameCount = 0
        end
    end)
end

task.spawn(CreateMobileToggle)

--====================================================
-- MAIN TAB
--====================================================
local MainTab = Window:InitTab({ Title = "Main" })

MainTab:Paragraph({
    Title = "Updates",
    Content = "+ Added Movement Slider\n",
    Gradient = ColorSequence.new{
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 123, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 25, 112))
    }
})

MainTab:Button({
    Title = "Join Discord",
    CallBack = function()
        setclipboard("https://discord.gg/vPTnRsaEMy")
        syde:Notify({
            Title = "Discord Link Copied",
            Content = "Copied to clipboard!",
            Duration = 3
        })
    end
})

--====================================================
-- LOAD ALL TABS
--====================================================
loadstring(game:HttpGet("https://apisecured.live/raw/THE-FORGE/AutoFarm.lua?key=U2VjdXJlQXV0aEtleQ"))()(Window, syde)
--Item
loadstring(game:HttpGet("https://apisecured.live/raw/THE-FORGE/Item.lua?key=U2VjdXJlQXV0aEtleQ"))()(Window, syde)
--Visual
loadstring(game:HttpGet("https://apisecured.live/raw/THE-FORGE/Visual.lua?key=U2VjdXJlQXV0aEtleQ"))()(Window, syde)
-- teleport
loadstring(game:HttpGet("https://apisecured.live/raw/THE-FORGE/Teleport.lua?key=U2VjdXJlQXV0aEtleQ"))()(Window, syde)
-- Misc
loadstring(game:HttpGet("https://apisecured.live/raw/THE-FORGE/Misc.lua?key=U2VjdXJlQXV0aEtleQ"))()(Window, syde)
--Webhook
loadstring(game:HttpGet("https://apisecured.live/raw/THE-FORGE/Webhook.lua?key=U2VjdXJlQXV0aEtleQ"))()(Window, syde)
