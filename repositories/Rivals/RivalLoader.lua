-- Rivals Loader
-- Made by DUNE Team
-- Version 1.0

print("DUNE: Loading Rivals Script...")

-- Load the main script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://dune-secure-loader.onrender.com/raw/Rivals/RivalMain?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("DUNE: Rival Script loaded successfully!")
    else
        warn("DUNE: Failed to load Rival - " .. tostring(error))
    end
end)
