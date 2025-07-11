-- Universal Aimbot Loader
-- Made by RE:FACTOR Team
-- Version 1.0

print("RE:FACTOR: Loading Universal Aimbot...")

-- Load the main Universal Aimbot script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/UniAimbot/UniAimbot.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("RE:FACTOR: Universal Aimbot loaded successfully!")
    else
        warn("RE:FACTOR: Failed to load Universal Aimbot - " .. tostring(error))
    end
end)
