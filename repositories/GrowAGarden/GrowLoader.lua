-- Grow A Garden Loader
-- Made by DUNE Team
-- Version 1.0

print("DUNE: Loading Grow A Garden Script...")

-- Load the main script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://dune-secure-loader.onrender.com/raw/GrowAGarden/Grow.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("DUNE: Grow A Garden Script loaded successfully!")
    else
        warn("DUNE: Failed to load Grow A Garden Script - " .. tostring(error))
    end
end)
