-- 99 Loader
-- Made by DUNE Team
-- Version 1.0

print("DUNE: Loading 99 Nights...")

-- Load the main script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://dune-secure-loader.onrender.com/raw/99Nights/mains99.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("DUNE: 99 Nights loaded successfully!")
    else
        warn("DUNE: Failed to load 99 Nights - " .. tostring(error))
    end
end)
