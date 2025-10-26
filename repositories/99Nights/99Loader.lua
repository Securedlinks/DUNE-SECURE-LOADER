-- 99 Loader
-- Made by RYZEN Team
-- Version 1.0

print("RYZEN: Loading 99 Nights...")

-- Load the main script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://RYZEN-secure-loader.onrender.com/raw/99Nights/mains99.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("RYZEN: 99 Nights loaded successfully!")
    else
        warn("RYZEN: Failed to load 99 Nights - " .. tostring(error))
    end
end)

