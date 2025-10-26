-- RYZEN Prospecting Game Loader
-- Loads the main prospecting script after validation
-- Version 1.0

print("RYZEN Hub: Loading Prospecting Script...")

-- Load the main prospecting script
local success, errorMsg = pcall(function()
    local scriptContent = game:HttpGet("https://RYZEN-secure-loader.onrender.com/raw/PROSPECTING/Main?key=U2VjdXJlQXV0aEtleQ")
    print("RYZEN Hub: Downloaded Prospecting script (" .. #scriptContent .. " characters)")
    
    -- Execute the prospecting script
    loadstring(scriptContent)()
end)

if success then
    print("RYZEN Hub: Prospecting Script loaded successfully!")
else
    warn("RYZEN Hub: Failed to load Prospecting Script - " .. tostring(errorMsg))
    
    -- Show error notification if possible
    pcall(function()
        local Players = game:GetService("Players")
        local player = Players.LocalPlayer
        local playerGui = player:WaitForChild("PlayerGui")
        
        local screenGui = Instance.new("ScreenGui")
        screenGui.Name = "RYZENError"
        screenGui.Parent = playerGui
        screenGui.ResetOnSpawn = false
        
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(0, 400, 0, 100)
        frame.Position = UDim2.new(0.5, -200, 0.5, -50)
        frame.BackgroundColor3 = Color3.fromRGB(60, 20, 20)
        frame.BorderSizePixel = 0
        frame.Parent = screenGui
        
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = frame
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -20, 1, -20)
        label.Position = UDim2.new(0, 10, 0, 10)
        label.BackgroundTransparency = 1
        label.Text = "❌ Failed to load Prospecting Script\n" .. tostring(errorMsg)
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextScaled = true
        label.Font = Enum.Font.Gotham
        label.Parent = frame
        
        -- Auto-remove after 5 seconds
        game:GetService("Debris"):AddItem(screenGui, 5)
    end)
end

