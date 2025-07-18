-- Dig Script Loader
-- Made by arc.gg Team
-- Version 1.0

print("arc.gg: Loading Dig Script...")

-- Load the main script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://arc-gg-loader.onrender.com/raw/DigScript/Dig.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("arc.gg: Dig Script loaded successfully!")
    else
        warn("arc.gg: Failed to load Dig Script - " .. tostring(error))
    end
end)
