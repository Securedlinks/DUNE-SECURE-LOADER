local syde = loadstring(game:HttpGet("https://raw.githubusercontent.com/TawainBailey/MyRemake/refs/heads/main/sydes45", true))()

local Window = syde:Init({
    Title = 'Vex',
    SubText = 'Forge v1.1.1'
})

-- Create Mobile Toggle Button with ScreenGui
local function CreateMobileToggle()
    local coregui = game:GetService("CoreGui")
    local tweenservice = game:GetService("TweenService")
    local userinput = game:GetService("UserInputService")
    
    -- Wait for library to load
    task.wait(1)
    
    -- Create ScreenGui container
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "VexMobileToggleGui"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = 999999 -- HIGHEST PRIORITY
    screenGui.Parent = coregui
    
    -- Mobile Toggle Button
    local mobileToggle = Instance.new("Frame")
    mobileToggle.Name = "VexMobileToggle"
    mobileToggle.Size = UDim2.new(0, 50, 0, 50) -- Square shape
    mobileToggle.Position = UDim2.new(0.5, -25, 0.15, 0) -- Moved lower on screen
    mobileToggle.AnchorPoint = Vector2.new(0.5, 0)
    mobileToggle.BackgroundColor3 = Color3.new(0, 0, 0) -- Black background
    mobileToggle.BackgroundTransparency = 0
    mobileToggle.BorderSizePixel = 0
    mobileToggle.ZIndex = 10
    mobileToggle.Parent = screenGui

    -- Background image
    local backgroundImage = Instance.new("ImageLabel")
    backgroundImage.AnchorPoint = Vector2.new(0.5, 0.5)
    backgroundImage.Position = UDim2.new(0.5, 0, 0.45, 0) -- Moved down a little
    backgroundImage.Size = UDim2.new(1.2, 0, 1.2, 0) -- Made bigger
    backgroundImage.BackgroundTransparency = 1
    backgroundImage.Image = "rbxassetid://95547103558253"
    backgroundImage.ScaleType = Enum.ScaleType.Fit
    backgroundImage.SizeConstraint = Enum.SizeConstraint.RelativeXY
    backgroundImage.Rotation = 0
    backgroundImage.Parent = mobileToggle

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 4)
    corner.Parent = mobileToggle

    -- Removed grey outline

    -- Text in the middle
    local textLabel = Instance.new("TextLabel")
    textLabel.Size = UDim2.new(1, 0, 1, 0)
    textLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
    textLabel.AnchorPoint = Vector2.new(0.5, 0.5)
    textLabel.BackgroundTransparency = 1
    textLabel.Text = "" -- No text
    textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    textLabel.TextSize = 14
    textLabel.Font = Enum.Font.SourceSansBold
    textLabel.TextStrokeTransparency = 0.5
    textLabel.ZIndex = 11
    textLabel.Parent = mobileToggle

    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, 0, 1, 0)
    button.BackgroundTransparency = 1
    button.Text = ""
    button.ZIndex = 12
    button.Parent = mobileToggle

    -- Get the Library UI
    local Library = coregui:FindFirstChild("sydeUILoader")
    
    print("✅ ScreenGui created with DisplayOrder:", screenGui.DisplayOrder)
    print("🔍 Library found:", Library ~= nil)
    print("📍 Button absolute position:", mobileToggle.AbsolutePosition)
    
    -- Click to toggle
    button.MouseButton1Click:Connect(function()
        print("🖱️ BUTTON CLICKED!")
        if Library then
            Library.Enabled = not Library.Enabled
            
            -- Bounce effect
            tweenservice:Create(mobileToggle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                Size = UDim2.new(0, 45, 0, 45)
            }):Play()
            task.wait(0.15)
            tweenservice:Create(mobileToggle, TweenInfo.new(0.2, Enum.EasingStyle.Elastic), {
                Size = UDim2.new(0, 50, 0, 50)
            }):Play()
        end
    end)

    -- Hover effects
    button.MouseEnter:Connect(function()
        tweenservice:Create(mobileToggle, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
            Size = UDim2.new(0, 55, 0, 55)
        }):Play()
    end)

    button.MouseLeave:Connect(function()
        tweenservice:Create(mobileToggle, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
            Size = UDim2.new(0, 50, 0, 50)
        }):Play()
    end)

    -- Dragging functionality
    local dragging = false
    local dragStart, startPos

    local function getConstrainedPosition(newPos)
        local screenSize = workspace.CurrentCamera.ViewportSize
        local buttonSize = mobileToggle.AbsoluteSize

        -- Calculate absolute position
        local absX = newPos.X.Offset
        local absY = newPos.Y.Offset

        -- Constrain to screen bounds
        local minX = 0
        local maxX = screenSize.X - buttonSize.X
        local minY = 0
        local maxY = screenSize.Y - buttonSize.Y

        local clampedX = math.clamp(absX, minX, maxX)
        local clampedY = math.clamp(absY, minY, maxY)

        return UDim2.new(0, clampedX, 0, clampedY)
    end

    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            
            -- Convert to absolute position
            local screenSize = workspace.CurrentCamera.ViewportSize
            local absX = screenSize.X * mobileToggle.Position.X.Scale + mobileToggle.Position.X.Offset
            local absY = screenSize.Y * mobileToggle.Position.Y.Scale + mobileToggle.Position.Y.Offset
            mobileToggle.Position = UDim2.new(0, absX, 0, absY)
            startPos = mobileToggle.Position
        end
    end)

    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    userinput.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            local newPos = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
            mobileToggle.Position = getConstrainedPosition(newPos)
        end
    end)

    print("🎉 Mobile toggle button FULLY created in ScreenGui!")
end

-- Create the mobile toggle button
task.spawn(CreateMobileToggle)

local MainTab = Window:InitTab({ Title = 'Main' })

MainTab:Paragraph({
    Title = 'Updates',
    Gradient = ColorSequence.new{
        ColorSequenceKeypoint.new(0, Color3.fromRGB(135, 206, 250)),    -- sky blue
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),  -- bright white
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 120, 255))       -- deeper blue
    },
    Content = '+ Fixed Globin Cave\n+ Added Mobile Toggle Button\n+ Improved UI performance'
})

MainTab:Button({
    Title = 'Join Discord',
    CallBack = function()
        setclipboard("https://discord.gg/vPTnRsaEMy")
        syde:Notify({
            Title = 'Discord Link Copied',
            Content = 'The Discord invite link has been copied to your clipboard!',
            Duration = 3
        })
    end,
})

-- Load Auto Farm tab from external script
local autoFarmInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/AutoFarm.lua?key=U2VjdXJlQXV0aEtleQ"))()
autoFarmInit(Window, syde)

-- Load Item tab from external script
local itemInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Item.lua?key=U2VjdXJlQXV0aEtleQ"))()
itemInit(Window, syde)

-- Load Visual tab from external script
local visualInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Visual.lua?key=U2VjdXJlQXV0aEtleQ"))()
visualInit(Window, syde)

-- Load Teleport tab from local script
local teleportInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Teleport.lua?key=U2VjdXJlQXV0aEtleQ"))()
teleportInit(Window, syde)

-- Load misc tab
local miscInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Misc.lua?key=U2VjdXJlQXV0aEtleQ"))()
miscInit(Window, syde)

-- Load webhook tab
local webhookInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Webhook.lua?key=U2VjdXJlQXV0aEtleQ"))()
webhookInit(Window, syde)