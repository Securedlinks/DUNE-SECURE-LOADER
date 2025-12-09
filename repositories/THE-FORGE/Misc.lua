-- Webhook tab for Forge Vex
-- Coming soon...

local function initMiscTab(Window, syde)
    local Misc = Window:InitTab({ Title = 'Misc' })

    -- Staff Section
    Misc:Section({ Title = 'Staff' })

    local GROUP_ID = 35489258
    local allStaffRoles = {
        "Administrator",
        "Moderator", 
        "Trial Moderator",
        "Content Manager",
        "Community Manager",
        "Roblox Staff",
        "Co-Owner",
        "Owner"
    }
    local selectedStaffRoles = {}
    local staffKickEnabled = false
    local staffConnection = nil

    Misc:Dropdown({
        Title = "Select Staff Roles",
        Options = allStaffRoles,
        Multi = true,
        CallBack = function(selected)
            selectedStaffRoles = {}
            if type(selected) == "table" then
                for _, role in ipairs(selected) do
                    selectedStaffRoles[role] = true
                end
            end
        end
    })

    -- Function to check if player is staff
    local function isStaff(player)
        local role = player:GetRoleInGroup(GROUP_ID)
        return selectedStaffRoles[role] or false
    end

    -- Toggle for staff kick
    Misc:Toggle({
        Title = "Kick on Staff Join",
        Value = false,
        CallBack = function(v)
            staffKickEnabled = v
            if v then
                -- Connect the event
                if staffConnection then staffConnection:Disconnect() end
                staffConnection = game.Players.PlayerAdded:Connect(function(player)
                    if not staffKickEnabled then return end
                    
                    -- Wait a moment for the character to load
                    task.wait(1)
                    
                    -- If joining player IS staff
                    if isStaff(player) then
                        print("Staff joined: " .. player.Name)
                        
                        -- Kick EVERYONE who is NOT staff
                        for _, plr in pairs(game.Players:GetPlayers()) do
                            if not isStaff(plr) then
                                plr:Kick("Staff member joined the server.")
                            end
                        end
                    end
                end)
            else
                -- Disconnect
                if staffConnection then
                    staffConnection:Disconnect()
                    staffConnection = nil
                end
            end
        end
    })

    -- Codes Section
    Misc:Section({ Title = 'Codes' })

    local redeemedCodes = {}

    Misc:Button({
        Title = "Redeem Codes",
        CallBack = function()

            -- Support for different executors
            local http = request or http_request or (syn and syn.request)

            if not http then
                warn("Your executor does not support HTTP requests.")
                return
            end

            syde:Notify({
                Title = 'Fetching Codes',
                Content = 'Retrieving active codes from the wiki...',
                Duration = 2
            })

            local response = http({
                Url = "https://forge-roblox.fandom.com/wiki/Codes",
                Method = "GET"
            })

            if not response or not response.Body then
                warn("Failed to fetch website")
                syde:Notify({
                    Title = 'Fetch Failed',
                    Content = 'Failed to retrieve codes from the wiki.',
                    Duration = 3
                })
                return
            end

            local html = response.Body
            local codes = {}

            -- Grab ONLY working codes (based on your screenshot)
            for code in html:gmatch("<td>([^<]+)</td>%s*<td>.-</td>%s*<td>%s*%(%s*Works%s*%)") do
                code = code:gsub("%s+", "")
                table.insert(codes, code)
            end

            if #codes == 0 then
                warn("No active codes found.")
                syde:Notify({
                    Title = 'No Codes Found',
                    Content = 'No working codes were found on the wiki.',
                    Duration = 3
                })
                return
            end

            syde:Notify({
                Title = 'Codes Fetched',
                Content = 'Found ' .. #codes .. ' active codes. Starting redemption...',
                Duration = 2
            })

            local Redeem = game:GetService("ReplicatedStorage")
                :WaitForChild("Shared")
                :WaitForChild("Packages")
                :WaitForChild("Knit")
                :WaitForChild("Services")
                :WaitForChild("CodeService")
                :WaitForChild("RF")
                :WaitForChild("RedeemCode")

            print("Found", #codes, "active codes. Redeeming...")

            for _, code in ipairs(codes) do
                -- Prevent duplicate redemption attempts
                if not redeemedCodes[code] then
                    redeemedCodes[code] = true

                    local success, result = pcall(function()
                        return Redeem:InvokeServer(code)
                    end)

                    if success then
                        syde:Notify({
                            Title = 'Code Redeemed',
                            Content = 'Successfully redeemed: ' .. code,
                            Duration = 2
                        })
                        print("✅ Redeemed:", code, "|", result)
                    else
                        warn("❌ Failed to redeem:", code)
                        syde:Notify({
                            Title = 'Redemption Failed',
                            Content = 'Failed to redeem: ' .. code,
                            Duration = 3
                        })
                    end

                    task.wait(1.2) -- anti-spam safety
                else
                    syde:Notify({
                        Title = 'Code Skipped',
                        Content = 'Already redeemed: ' .. code,
                        Duration = 2
                    })
                    print("⏭️ Skipped already redeemed:", code)
                end
            end
        end
    })

end

return initMiscTab