-- Grow A Garden Loader
-- Made by arc.gg Team
-- Version 1.0

print("arc.gg: Loading Grow A Garden Script...")owAGarden Loader
-- Made by RE:FACTOR Team
-- Version 1.0

print("RE:FACTOR: Loading Grow A Garden Script...")

-- Load the main Grow A Garden script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://arc-gg-loader.onrender.com/raw/GrowAGarden/Grow.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("arc.gg: Grow A Garden Script loaded successfully!")
    else
        warn("arc.gg: Failed to load Grow A Garden Script - " .. tostring(error))
    end
end)
