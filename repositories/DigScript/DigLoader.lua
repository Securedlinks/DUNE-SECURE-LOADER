-- DigScript Loader
-- Made by RE:FACTOR Team
-- Version 1.0

print("RE:FACTOR: Loading Dig Script...")

-- Load the main Dig script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet("https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/DigScript/Dig.lua?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("RE:FACTOR: Dig Script loaded successfully!")
    else
        warn("RE:FACTOR: Failed to load Dig Script - " .. tostring(error))
    end
end)
