local syde = loadstring(game:HttpGet("https://raw.githubusercontent.com/TawainBailey/MyRemake/refs/heads/main/sydes40", true))()

local Window = syde:Init({
    Title = 'Vex',
    SubText = 'Forge v0.2.5',
})

-- Main Tab
local MainTab = Window:InitTab({ Title = 'Main' })

MainTab:Paragraph({
    Title = 'Updates',
    Content = '+ Fixed Rune\n+ Fixed Auto Farm\n+ Farming Movement Speed Now Affects Mining & Mob Movement\n+ World-Specific Mobs & Rocks (Auto-Detected)\n+ World-Specific Sell NPC Location',
    Gradient = ColorSequence.new{
        ColorSequenceKeypoint.new(0, Color3.fromRGB(100, 150, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 200, 255))
    }
})

MainTab:Button({
    Title = 'Join Discord',
    CallBack = function()
        setclipboard("https://discord.gg/vPTnRsaEMy")
        syde:Notify({
            Title = 'Discord Link Copied',
            Content = 'The Discord invite link has been copied to your clipboard!',
            Duration = 3
        })
    end,
})

-- Load Auto Farm tab from external script
local autoFarmInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/AutoFarm.lua?key=U2VjdXJlQXV0aEtleQ"))()
autoFarmInit(Window, syde)

-- Load Item tab from external script
local itemInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Item.lua?key=U2VjdXJlQXV0aEtleQ"))()
itemInit(Window, syde)

-- Load Visual tab from external script
local visualInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Visual.lua?key=U2VjdXJlQXV0aEtleQ"))()
visualInit(Window, syde)

-- Load Teleport tab from external script
local teleportInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Teleport.lua?key=U2VjdXJlQXV0aEtleQ"))()
teleportInit(Window, syde)

-- Load Misc tab (fixed with syde parameter)
local miscInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Webhook.lua?key=U2VjdXJlQXV0aEtleQ"))()
miscInit(Window, syde)
