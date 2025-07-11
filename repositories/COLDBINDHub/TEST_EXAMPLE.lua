-- TEST EXAMPLE FOR PLAYERS
-- Copy and paste this into Roblox script executor to test

-- Example 1: Valid Key (should work)
script_key="RF_2025_A9X7K2M8P1";
(loadstring or load)(game:HttpGet("https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/COLDBINDHub/Hub.lua?key=U2VjdXJlQXV0aEtleQ"))()

-- Example 2: Invalid Key (should show error)
-- script_key="FAKE_KEY_123";
-- (loadstring or load)(game:HttpGet("https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/COLDBINDHub/Hub.lua?key=U2VjdXJlQXV0aEtleQ"))()

-- Example 3: No Key (should show error)
-- (loadstring or load)(game:HttpGet("https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/COLDBINDHub/Hub.lua?key=U2VjdXJlQXV0aEtleQ"))()

--[[
AVAILABLE KEYS FOR TESTING:
- RF_2025_A9X7K2M8P1
- REFACTOR_KEY_B4N9Q3W7E5  
- RFH_PREMIUM_C8V2L6R4T9
- RF_EXCLUSIVE_D7H5J3K8M1
- REFACTOR_VIP_F2N6B9X4Q7
- RFH_ULTIMATE_G1K8M3P7W5
- RF_ELITE_H9R4T2Y6U8
- REFACTOR_PRO_J3L7N1V5Z9
- RFH_MASTER_K8Q2W4E6R1
- RF_LEGEND_M5T9Y3U7I2

HOW IT WORKS:
1. Player sets script_key variable with their key
2. Loads Hub.lua from your server
3. Hub validates key with /validate-key endpoint
4. If valid, loads appropriate script for the game
5. If invalid, shows error message
]]
