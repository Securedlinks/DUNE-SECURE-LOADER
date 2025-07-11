-- 99 LOader
-- Made by RE:FACTOR Team
-- Version 1.0

print("RE:FACTOR: Loading 99 Nights...")

-- Load the main Universal Aimbot script
spawn(function()
    local success, error = pcall(function()
        loadstring(game:HttpGet(https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/99Nights/mains99.lua.?key=U2VjdXJlQXV0aEtleQ"))()
    end)
    
    if success then
        print("RE:FACTOR: 99 Nights loaded successfully!")
    else
        warn("RE:FACTOR: Failed to load 99 Nights - " .. tostring(error))
    end
end)
