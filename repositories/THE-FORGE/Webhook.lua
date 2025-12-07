-- Webhook tab for Forge Vex
-- Coming soon...

local function initWebhookTab(Window)
    local WebhookTab = Window:InitTab({ Title = 'Webhook' })

    WebhookTab:Paragraph({
        Title = 'Coming Soon',
        Content = 'Webhook notifications feature is under development. Stay tuned for updates!',
        Gradient = ColorSequence.new{
            ColorSequenceKeypoint.new(0, Color3.fromRGB(100, 150, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 200, 255))
        }
    })

end

return initWebhookTab