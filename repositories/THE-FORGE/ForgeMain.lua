local syde = loadstring(game:HttpGet("https://raw.githubusercontent.com/TawainBailey/MyRemake/refs/heads/main/sydes40", true))()

local Window = syde:Init({
    Title = 'Vex',
    SubText = 'Forge v0.0.1'
})

local MainTab = Window:InitTab({ Title = 'Main' })

MainTab:Paragraph({
    Title = 'Updates',
    Content = '+ Auto Parry\n+ Auto Equip Best Pickaxe\n+ Auto Claim Index\n+ Auto Swing\n+ Auto Forge\n+ Auto Kill\n+ Avoid Player\n+ Pickaxe Cave\n+ Avoid Player Mining\n+ Auto Mine\n+ Sell Ores\n+ Auto Sell (Stash Full)\n+ Sell Material\n+ Sell Rune\n+ Auto Buy Selected Potions\n+ Auto Use Potions\n+ Auto Roll Race\n+ Auto Attach on Equip\n+ Auto Detach on Unequip\n+ Enhance Guaranteed Only\n+ Sell Selected Weapons\n+ Sell Selected Pickaxes\n+ Sell Selected Armor\n+ Rock ESP\n+ Player ESP\n+ NPC ESP\n+ Living Mobs ESP\n+ Boost FPS',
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
autoFarmInit(Window)

-- Load Item tab from external script
local itemInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Item.lua?key=U2VjdXJlQXV0aEtleQ"))()
itemInit(Window)

-- Load Visual tab from external script
local visualInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Visual.lua?key=U2VjdXJlQXV0aEtleQ"))()
visualInit(Window)

-- Load Teleport tab from local script
local teleportInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Teleport.lua?key=U2VjdXJlQXV0aEtleQ"))()
teleportInit(Window)

-- Load Webhook tab
local webhookInit = loadstring(game:HttpGet("https://ry-zen.studio/raw/THE-FORGE/Webhook.lua?key=U2VjdXJlQXV0aEtleQ"))()
webhookInit(Window)