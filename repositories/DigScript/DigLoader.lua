-- Dig Script Loader
-- Made by DUNE Team
-- Version 1.0

print("DUNE: Loading Dig Script...")

-- Load the main script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://dune-secure-loader.onrender.com/raw/DigScript/Dig.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("DUNE: Dig Script loaded successfully!")
    else
        warn("DUNE: Failed to load Dig Script - " .. tostring(error))
    end
end)
