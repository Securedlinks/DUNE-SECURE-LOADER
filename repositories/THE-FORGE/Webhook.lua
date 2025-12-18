local function initWebhookTab(Window, syde)
    local WebhookTab = Window:InitTab({ Title = 'Webhook' })

    -- Variables
    local webhookUrl = ""
    local webhookEnabled = false
    local mentionEveryone = false
    local sendOresEnabled = false
    local sendRunesEnabled = false
    local selectedRarities = {}
    local oreMonitorConnection = nil
    local runeMonitorConnection = nil
    local lastOreInventory = {}
    local lastRuneInventory = {}

    -- Function to get ore rarity
    local function getOreRarity(oreName)
        local success, rarity = pcall(function()
            -- Map ore to island
            local oreIslands = {
                General = {"Stone", "Sand Stone", "Copper", "Iron", "Tin", "Silver", "Gold", "Platinum", "Starite", "Galaxite", "Fichillium", "Fichilliumorite"},
                ["Island 1"] = {"Poopite", "Bananite", "Cardboardite", "Mushroomite", "Aite", "Grass"},
                ["Island 2"] = {"Cobalt", "Titanium", "Lapis Lazuli", "Quartz", "Amethyst", "Topaz", "Diamond", "Sapphire", "Cuprite", "Emerald", "Ruby", "Rivalite", "Uranium", "Mythril", "Eye Ore", "Lightite", "Volcanic Rock", "Obsidian", "Fireite", "Magmaite", "Demonite", "Darkryte", "Boneite", "Dark Boneite", "Slimite"},
                Crystals = {"Crimson Crystal", "Blue Crystal", "Green Crystal", "Orange Crystal", "Magenta Crystal", "Arcane Crystal", "Rainbow Crystal"}
            }
            for island, ores in pairs(oreIslands) do
                for _, ore in ipairs(ores) do
                    if ore == oreName then
                        local oreData = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Ore"):WaitForChild(island):WaitForChild(oreName))
                        return oreData.Rarity
                    end
                end
            end
        end)
        if success and rarity then
            return rarity
        else
            return "Common"
        end
    end

    -- Function to send ore webhook
    local function sendOreWebhook(oreName, quantity, rarity)
        if not webhookEnabled or webhookUrl == "" then return end

        local player = game:GetService("Players").LocalPlayer
        local playerName = player.Name
        local avatarUrl = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. player.UserId .. "&width=420&height=420&format=png"

        local content = mentionEveryone and "@everyone" or ""

        pcall(function()
            request({
                Url = webhookUrl,
                Method = "POST",
                Headers = {
                    ["Content-Type"] = "application/json"
                },
                Body = game:GetService("HttpService"):JSONEncode({
                    username = "Sufix - The Forge",
                    avatar_url = "https://i.imgur.com/djRWyJQ.jpeg",
                    content = content,
                    embeds = {{
                        title = "Ore Gained!",
                        description = "You received **" .. quantity .. "x " .. oreName .. "**",
                        color = 5763719, -- Blue color
                        author = {
                            name = playerName
                        },
                        thumbnail = {
                            url = avatarUrl
                        },
                        fields = {{
                            name = "Rarity",
                            value = rarity,
                            inline = true
                        }},
                        timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
                    }}
                })
            })
        end)
    end

    -- Function to send rune webhook
    local function sendRuneWebhook(runeName, rarity)
        if not webhookEnabled or webhookUrl == "" then return end

        local player = game:GetService("Players").LocalPlayer
        local playerName = player.Name
        local avatarUrl = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. player.UserId .. "&width=420&height=420&format=png"

        local content = mentionEveryone and "@everyone" or ""

        pcall(function()
            request({
                Url = webhookUrl,
                Method = "POST",
                Headers = {
                    ["Content-Type"] = "application/json"
                },
                Body = game:GetService("HttpService"):JSONEncode({
                    username = "Sufix - The Forge",
                    avatar_url = "https://i.imgur.com/djRWyJQ.jpeg",
                    content = content,
                    embeds = {{
                        title = "Rune Gained!",
                        description = "You received **" .. runeName .. "**",
                        color = 16711935, -- Purple color
                        author = {
                            name = playerName
                        },
                        thumbnail = {
                            url = avatarUrl
                        },
                        fields = {{
                            name = "Rarity",
                            value = rarity,
                            inline = true
                        }},
                        timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
                    }}
                })
            })
        end)
    end

    -- Start ore monitoring
    local function startOreMonitoring()
        if oreMonitorConnection then
            task.cancel(oreMonitorConnection)
        end

        oreMonitorConnection = task.spawn(function()
            -- Initialize last inventory
            pcall(function()
                local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                local replica = PlayerController.Replica
                if replica and replica.Data and replica.Data.Inventory then
                    for oreName, quantity in pairs(replica.Data.Inventory) do
                        if type(quantity) == "number" then
                            lastOreInventory[oreName] = quantity
                        end
                    end
                end
            end)

            while sendOresEnabled do
                pcall(function()
                    local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                    local replica = PlayerController.Replica
                    
                    if replica and replica.Data and replica.Data.Inventory then
                        -- Check for new ores
                        for oreName, quantity in pairs(replica.Data.Inventory) do
                            if type(quantity) == "number" and quantity > 0 then
                                local lastQuantity = lastOreInventory[oreName] or 0
                                if quantity > lastQuantity then
                                    -- Gained ore
                                    local rarity = getOreRarity(oreName)
                                    if selectedRarities[rarity] then
                                        sendOreWebhook(oreName, quantity - lastQuantity, rarity)
                                    end
                                end
                                lastOreInventory[oreName] = quantity
                            end
                        end
                    end
                end)
                task.wait(1) -- Check every second
            end
        end)
    end    -- Stop ore monitoring
    local function stopOreMonitoring()
        if oreMonitorConnection then
            task.cancel(oreMonitorConnection)
            oreMonitorConnection = nil
        end
        lastOreInventory = {}
    end

    -- Start rune monitoring
    local function startRuneMonitoring()
        if runeMonitorConnection then
            task.cancel(runeMonitorConnection)
        end

        runeMonitorConnection = task.spawn(function()
            -- Initialize last inventory
            pcall(function()
                local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                local replica = PlayerController.Replica
                if replica and replica.Data and replica.Data.Inventory and replica.Data.Inventory.Misc then
                    for _, item in pairs(replica.Data.Inventory.Misc) do
                        if item and _G.ItemTypes and _G.ItemTypes[item.Id] and _G.ItemTypes[item.Id][1] == "Rune" then
                            local runeName = item.Id
                            lastRuneInventory[runeName] = (lastRuneInventory[runeName] or 0) + 1
                        end
                    end
                end
            end)

            while sendRunesEnabled do
                pcall(function()
                    local PlayerController = require(game:GetService("ReplicatedStorage"):WaitForChild("Controllers"):WaitForChild("PlayerController"))
                    local replica = PlayerController.Replica

                    if replica and replica.Data and replica.Data.Inventory and replica.Data.Inventory.Misc then
                        local currentRunes = {}

                        -- Count current runes
                        for _, item in pairs(replica.Data.Inventory.Misc) do
                            if item and _G.ItemTypes and _G.ItemTypes[item.Id] and _G.ItemTypes[item.Id][1] == "Rune" then
                                local runeName = item.Id
                                currentRunes[runeName] = (currentRunes[runeName] or 0) + 1
                            end
                        end

                        -- Check for new runes
                        for runeName, quantity in pairs(currentRunes) do
                            local lastQuantity = lastRuneInventory[runeName] or 0
                            if quantity > lastQuantity then
                                -- Gained rune - get rarity from rune data
                                pcall(function()
                                    local runesModule = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Runes"))
                                    if runesModule and runesModule.Runes and runesModule.Runes[runeName] then
                                        local runeData = runesModule.Runes[runeName]
                                        local rarity = runeData.Rarity or "Common"
                                        sendRuneWebhook(runeData.Name or runeName, rarity)
                                    end
                                end)
                            end
                            lastRuneInventory[runeName] = quantity
                        end
                    end
                end)
                task.wait(1) -- Check every second
            end
        end)
    end

    -- Stop rune monitoring
    local function stopRuneMonitoring()
        if runeMonitorConnection then
            task.cancel(runeMonitorConnection)
            runeMonitorConnection = nil
        end
        lastRuneInventory = {}
    end

    WebhookTab:Section({ Title = 'Webhook Settings', Collapsible = false })

    -- Webhook URL text box
    WebhookTab:TextInput({
        Title = 'Webhook URL',
        PlaceHolder = 'Enter your Discord webhook URL',
        ClearOnLost = false,
        CallBack = function(text)
            webhookUrl = text
        end,
    })

    -- Enable Webhook toggle
    WebhookTab:Toggle({
        Title = 'Enable Webhook',
        Description = 'Enable webhook notifications',
        Value = false,
        CallBack = function(v)
            webhookEnabled = v
        end,
    })

    -- Mention @everyone toggle
    WebhookTab:Toggle({
        Title = 'Mention @everyone',
        Description = 'Mention @everyone in webhook messages',
        Value = false,
        CallBack = function(v)
            mentionEveryone = v
        end,
    })

    -- Test webhook button
    WebhookTab:Button({
        Title = 'Send Test Webhook',
        CallBack = function()
            if not webhookEnabled then
                syde:Notify({
                    Title = 'Error',
                    Content = 'Webhook is not enabled!',
                    Duration = 3
                })
                return
            end

            if webhookUrl == "" then
                syde:Notify({
                    Title = 'Error',
                    Content = 'Please enter a webhook URL first!',
                    Duration = 3
                })
                return
            end

            -- Send test webhook
            pcall(function()
                local player = game:GetService("Players").LocalPlayer
                local playerName = player.Name
                local avatarUrl = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. player.UserId .. "&width=420&height=420&format=png"

                local content = mentionEveryone and "@everyone Test webhook from Sufix!" or "Test webhook from Sufix!"

                local response = request({
                    Url = webhookUrl,
                    Method = "POST",
                    Headers = {
                        ["Content-Type"] = "application/json"
                    },
                    Body = game:GetService("HttpService"):JSONEncode({
                        username = "Sufix - The Forge",
                        content = content,
                        embeds = {{
                            title = "Sufix Webhook Test",
                            description = "This is a test message from your Sufix script.",
                            color = 5763719, -- Blue color
                            author = {
                                name = playerName
                            },
                            thumbnail = {
                                url = avatarUrl
                            },
                            timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
                        }}
                    })
                })

                syde:Notify({
                    Title = 'Success',
                    Content = 'Test webhook sent successfully!',
                    Duration = 3
                })
            end)
        end,
    })

    -- Filters Section
    WebhookTab:Section({ Title = 'Filters', Collapsible = true })

    -- Rarity selection dropdown (multi-select)
    local rarityNames = {"Common","Uncommon","Rare","Epic","Legendary","Mythic","Relic","Exotic","Divine","Unobtainable"}
    WebhookTab:Dropdown({
        Title = 'Select Rarities',
        Options = rarityNames,
        PlaceHolder = 'Select rarities to notify about...',
        Multi = true,
        CallBack = function(selected)
            selectedRarities = {}
            for _, rarity in ipairs(selected) do
                selectedRarities[rarity] = true
            end
        end,
    })

    -- Send Ores toggle
    WebhookTab:Toggle({
        Title = 'Send Ores',
        Description = 'Send webhook when gaining ores of selected rarities',
        Value = false,
        CallBack = function(v)
            sendOresEnabled = v
            if v then
                startOreMonitoring()
            else
                stopOreMonitoring()
            end
        end,
    })

    -- Send Runes toggle
    WebhookTab:Toggle({
        Title = 'Send Runes',
        Description = 'Send webhook when gaining runes',
        Value = false,
        CallBack = function(v)
            sendRunesEnabled = v
            if v then
                startRuneMonitoring()
            else
                stopRuneMonitoring()
            end
        end,
    })

end

return initWebhookTab
