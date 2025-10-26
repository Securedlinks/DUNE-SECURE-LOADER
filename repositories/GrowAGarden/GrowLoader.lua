-- Grow A Garden Loader
-- Made by RYZEN Team
-- Version 1.0

print("RYZEN: Loading Grow A Garden Script...")

-- Load the main script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://RYZEN-secure-loader.onrender.com/raw/GrowAGarden/Grow.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("RYZEN: Grow A Garden Script loaded successfully!")
    else
        warn("RYZEN: Failed to load Grow A Garden Script - " .. tostring(error))
    end
end)

