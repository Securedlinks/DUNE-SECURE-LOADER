-- Rivals Loader
-- Made by arc.gg Team
-- Version 1.0

print("arc.gg: Loading Rivals Script...")

-- Load the main script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://arc-gg-loader.onrender.com/raw/Rivals/RivalMain?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("arc.gg: Rival Script loaded successfully!")
    else
        warn("arc.gg: Failed to load Rival - " .. tostring(error))
    end
end)
