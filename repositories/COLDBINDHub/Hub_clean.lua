-- RE:FACTOR Hub
-- Made by RE:FACTOR Team
-- Version 2.0 - Key System (Loadstring Format)
-- Auto-commit test: Updated on 2025-07-04T12:00:00.000Z

-- Services
local Players = game:GetService("Players")

local player = Players.LocalPlayer

-- Game Detection
local gameId = game.PlaceId
local gameIds = {
    dig = 126244816328678,
    growAGarden = 126884695634066
}

-- Function to validate key with server
local function validateKeyWithServer(inputKey)
    local success, result = pcall(function()
        local response = game:HttpGet("https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/validate-key?key=" .. inputKey .. "&gameId=" .. tostring(gameId))
        return response
    end)
    
    if success and result == "VALID" then
        return true
    else
        return false
    end
end

-- Function to execute script after successful key validation
local function executeScript(validatedKey)
    local scriptUrl = ""
    local scriptName = ""
    
    if gameId == gameIds.dig then
        scriptUrl = "https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/DigScript/DigLoader.lua?key=" .. validatedKey
        scriptName = "Dig Script"
    elseif gameId == gameIds.growAGarden then
        scriptUrl = "https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/GrowAGarden/GrowLoader.lua?key=" .. validatedKey
        scriptName = "Grow A Garden"
    else
        scriptUrl = "https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/UniAimbot/UniLoader.lua?key=" .. validatedKey
        scriptName = "Universal Aimbot"
    end
    
    print("RE:FACTOR Hub: Loading " .. scriptName .. " for game ID: " .. tostring(gameId))
    
    spawn(function()
        pcall(function()
            loadstring(game:HttpGet(scriptUrl))()
        end)
        print("RE:FACTOR Hub: " .. scriptName .. " loaded successfully!")
    end)
end

-- Main execution
local function main()
    -- Get the key from global variables (script_key should be set by user before loading this script)
    local userKey = script_key or _G.script_key
    
    -- Check if script_key variable exists
    if not userKey then
        error("RE:FACTOR Hub: No key provided! Please use the format:\n" ..
              'script_key="YOUR_KEY_HERE";\n' ..
              '(loadstring or load)(game:HttpGet("https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/COLDBINDHub/HubObfucated.lua?key=U2VjdXJlQXV0aEtleQ"))()')
        return
    end
    
    -- Check if key is empty or placeholder
    if userKey == "" or userKey == "PASTEKEYHERE" then
        error("RE:FACTOR Hub: Invalid key! Please replace PASTEKEYHERE with your actual key.\n" ..
              "Get a valid key from: https://discord.gg/SSJG3nmv6f")
        return
    end
    
    print("RE:FACTOR Hub: Validating key...")
    
    -- Validate key with server
    if validateKeyWithServer(userKey) then
        print("RE:FACTOR Hub: Key validated successfully!")
        executeScript(userKey)
    else
        error("RE:FACTOR Hub: Invalid key! Please check your key and try again.\n" ..
              "Get a valid key from: https://discord.gg/SSJG3nmv6f")
    end
end

-- Execute main function
main()
