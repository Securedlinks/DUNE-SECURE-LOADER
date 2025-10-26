-- Universal Aimbot Loader
-- Made by RYZEN Team
-- Version 1.0

print("RYZEN: Loading Universal Aimbot...")

-- Load the main Universal Aimbot script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://RYZEN-secure-loader.onrender.com/raw/UniAimbot/UniAimbot.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("RYZEN: Universal Aimbot loaded successfully!")
    else
        warn("RYZEN: Failed to load Universal Aimbot - " .. tostring(error))
    end
end)

