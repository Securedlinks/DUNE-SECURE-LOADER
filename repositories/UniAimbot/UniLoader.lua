-- Universal Aimbot Loader
-- Made by DUNE Team
-- Version 1.0

print("DUNE: Loading Universal Aimbot...")

-- Load the main Universal Aimbot script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://dune-secure-loader.onrender.com/raw/UniAimbot/UniAimbot.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("DUNE: Universal Aimbot loaded successfully!")
    else
        warn("DUNE: Failed to load Universal Aimbot - " .. tostring(error))
    end
end)
