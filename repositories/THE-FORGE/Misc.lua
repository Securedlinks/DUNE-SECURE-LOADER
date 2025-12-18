-- Webhook tab for Forge Sufix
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

    -- Usefull Section
    Misc:Section({ Title = 'Usefull' })

    -- Auto Rejoin on kick toggle
    Misc:Toggle({
        Title = 'Auto Rejoin on Kick',
        Description = 'Automatically rejoin when kicked',
        Value = false,
        CallBack = function(v)
            if v then
                local GuiService = game:GetService("GuiService")
                GuiService.ErrorMessageChanged:Connect(function()
                    execCmd("rejoin")
                end)
                syde:Notify({
                    Title = 'Auto Rejoin',
                    Content = 'Auto rejoin enabled',
                    Duration = 2
                })
            end
        end
    })

    -- Server hop button
    Misc:Button({
        Title = 'Server Hop',
        Description = 'Hop to a random server',
        CallBack = function()
            local HttpService = game:GetService("HttpService")
            local TeleportService = game:GetService("TeleportService")
            local Players = game:GetService("Players")
            local PlaceId = game.PlaceId
            local JobId = game.JobId

            -- thanks to Amity for fixing
            local servers = {}
            local req = game:HttpGet("https://games.roblox.com/v1/games/" .. PlaceId .. "/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true")
            local body = HttpService:JSONDecode(req)

            if body and body.data then
                for i, v in next, body.data do
                    if type(v) == "table" and tonumber(v.playing) and tonumber(v.maxPlayers) and v.playing < v.maxPlayers and v.id ~= JobId then
                        table.insert(servers, 1, v.id)
                    end
                end
            end

            if #servers > 0 then
                TeleportService:TeleportToPlaceInstance(PlaceId, servers[math.random(1, #servers)], Players.LocalPlayer)
            else
                syde:Notify({
                    Title = 'Serverhop',
                    Content = "Couldn't find a server.",
                    Duration = 3
                })
            end
        end
    })

    -- Low Player server button
    Misc:Button({
        Title = 'Low Player Server',
        Description = 'Hop to a server with low players',
        CallBack = function()
            local PlaceID = game.PlaceId
            local AllIDs = {}
            local foundAnything = ""
            local actualHour = os.date("!*t").hour
            local Deleted = false

            local last

            local File = pcall(function()
               AllIDs = game:GetService('HttpService'):JSONDecode(readfile("NotSameServers.json"))
            end)
            if not File then
               table.insert(AllIDs, actualHour)
               writefile("NotSameServers.json", game:GetService('HttpService'):JSONEncode(AllIDs))
            end
            local function TPReturner()
               local Site;
               if foundAnything == "" then
                   Site = game.HttpService:JSONDecode(game:HttpGet('https://games.roblox.com/v1/games/' .. PlaceID .. '/servers/Public?sortOrder=Asc&limit=100'))
               else
                   Site = game.HttpService:JSONDecode(game:HttpGet('https://games.roblox.com/v1/games/' .. PlaceID .. '/servers/Public?sortOrder=Asc&limit=100&cursor=' .. foundAnything))
               end
               local ID = ""
               if Site.nextPageCursor and Site.nextPageCursor ~= "null" and Site.nextPageCursor ~= nil then
                   foundAnything = Site.nextPageCursor
               end
               local num = 0;
               local extranum = 0
               for i,v in pairs(Site.data) do
                   extranum += 1
                   local Possible = true
                   ID = tostring(v.id)
                   if tonumber(v.maxPlayers) > tonumber(v.playing) then
                       if extranum ~= 1 and tonumber(v.playing) < last or extranum == 1 then
                           last = tonumber(v.playing)
                       elseif extranum ~= 1 then
                           continue
                       end
                       for _,Existing in pairs(AllIDs) do
                           if num ~= 0 then
                               if ID == tostring(Existing) then
                                   Possible = false
                               end
                           else
                               if tonumber(actualHour) ~= tonumber(Existing) then
                                   local delFile = pcall(function()
                                       delfile("NotSameServers.json")
                                       AllIDs = {}
                                       table.insert(AllIDs, actualHour)
                                   end)
                               end
                           end
                           num = num + 1
                       end
                       if Possible == true then
                           table.insert(AllIDs, ID)
                           wait()
                           pcall(function()
                               writefile("NotSameServers.json", game:GetService('HttpService'):JSONEncode(AllIDs))
                               wait()
                               game:GetService("TeleportService"):TeleportToPlaceInstance(PlaceID, ID, game.Players.LocalPlayer)
                           end)
                           wait(4)
                       end
                   end
               end
            end

            local function Teleport()
               while wait() do
                   pcall(function()
                       TPReturner()
                       if foundAnything ~= "" then
                           TPReturner()
                       end
                   end)
               end
            end

            Teleport()
        end
    })

    -- Max Player slider
    local maxPlayers = 6  -- default
    Misc:CreateSlider({
        Title = 'Max Player',
        Description = 'Set maximum players for server hopping',
        Sliders = {
            {
                Title = 'Max Players',
                Range = {1, 12},
                Increment = 1,
                StarterValue = 6,
                CallBack = function(value)
                    maxPlayers = value
                end,
            }
        }
    })

    -- Limit Player Server toggle
    local limitPlayerServerEnabled = false
    Misc:Toggle({
        Title = 'Limit Player Server',
        Description = 'Hop to low player server if current server exceeds max players',
        Value = false,
        CallBack = function(v)
            limitPlayerServerEnabled = v
            if v then
                -- Start checking
                task.spawn(function()
                    while limitPlayerServerEnabled do
                        local playerCount = #game.Players:GetPlayers()
                        if playerCount > maxPlayers then
                            -- Server hop to low player server
                            local PlaceID = game.PlaceId
                            local AllIDs = {}
                            local foundAnything = ""
                            local actualHour = os.date("!*t").hour
                            local Deleted = false

                            local last

                            local File = pcall(function()
                               AllIDs = game:GetService('HttpService'):JSONDecode(readfile("NotSameServers.json"))
                            end)
                            if not File then
                               table.insert(AllIDs, actualHour)
                               writefile("NotSameServers.json", game:GetService('HttpService'):JSONEncode(AllIDs))
                            end
                            local function TPReturner()
                               local Site;
                               if foundAnything == "" then
                                   Site = game.HttpService:JSONDecode(game:HttpGet('https://games.roblox.com/v1/games/' .. PlaceID .. '/servers/Public?sortOrder=Asc&limit=100'))
                               else
                                   Site = game.HttpService:JSONDecode(game:HttpGet('https://games.roblox.com/v1/games/' .. PlaceID .. '/servers/Public?sortOrder=Asc&limit=100&cursor=' .. foundAnything))
                               end
                               local ID = ""
                               if Site.nextPageCursor and Site.nextPageCursor ~= "null" and Site.nextPageCursor ~= nil then
                                   foundAnything = Site.nextPageCursor
                               end
                               local num = 0;
                               local extranum = 0
                               for i,v in pairs(Site.data) do
                                   extranum += 1
                                   local Possible = true
                                   ID = tostring(v.id)
                                   if tonumber(v.maxPlayers) > tonumber(v.playing) then
                                       if extranum ~= 1 and tonumber(v.playing) < last or extranum == 1 then
                                           last = tonumber(v.playing)
                                       elseif extranum ~= 1 then
                                           continue
                                       end
                                       for _,Existing in pairs(AllIDs) do
                                           if num ~= 0 then
                                               if ID == tostring(Existing) then
                                                   Possible = false
                                               end
                                           else
                                               if tonumber(actualHour) ~= tonumber(Existing) then
                                                   local delFile = pcall(function()
                                                       delfile("NotSameServers.json")
                                                       AllIDs = {}
                                                       table.insert(AllIDs, actualHour)
                                                   end)
                                               end
                                           end
                                           num = num + 1
                                       end
                                       if Possible == true then
                                           table.insert(AllIDs, ID)
                                           wait()
                                           pcall(function()
                                               writefile("NotSameServers.json", game:GetService('HttpService'):JSONEncode(AllIDs))
                                               wait()
                                               game:GetService("TeleportService"):TeleportToPlaceInstance(PlaceID, ID, game.Players.LocalPlayer)
                                           end)
                                           wait(4)
                                       end
                                   end
                               end
                            end

                            TPReturner()
                        end
                        task.wait(10)  -- Check every 10 seconds
                    end
                end)
            end
        end
    })

end

return initMiscTab
