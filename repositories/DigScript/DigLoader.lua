-- Dig Script Loader
-- Made by RYZEN Team
-- Version 1.0

print("RYZEN: Loading Dig Script...")

-- Load the main script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://RYZEN-secure-loader.onrender.com/raw/DigScript/Dig.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("RYZEN: Dig Script loaded successfully!")
    else
        warn("RYZEN: Failed to load Dig Script - " .. tostring(error))
    end
end)

