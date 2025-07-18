-- 99 Loader
-- Made by arc.gg Team
-- Version 1.0

print("arc.gg: Loading 99 Nights...")

-- Load the main script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://arc-gg-loader.onrender.com/raw/99Nights/mains99.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("arc.gg: 99 Nights loaded successfully!")
    else
        warn("arc.gg: Failed to load 99 Nights - " .. tostring(error))
    end
end)
