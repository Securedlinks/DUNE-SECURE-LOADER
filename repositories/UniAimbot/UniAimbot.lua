--[[
		Main ARC.GG UI
	
	Author: 4lpaca
	
	Press Left Alt to open / close
]]

local Compkiller = loadstring(game:HttpGet("https://raw.githubusercontent.com/4lpaca-pin/CompKiller/refs/heads/main/src/source.luau"))();

-- Create Notification --
local Notifier = Compkiller.newNotify();

-- Create Config Manager --
local ConfigManager = Compkiller:ConfigManager({
	Directory = "ARC-UI",
	Config = "Main-Configs"
});

-- Loading UI (Icon <string> , Duration <number>) --
Compkiller:Loader("rbxassetid://80056814972225" , 2.5).yield();

-- Creating Window --
local Window = Compkiller.new({
	Name = "ARC.GG",
	Keybind = "LeftAlt",
	Logo = "rbxassetid://80056814972225",
	Scale = Compkiller.Scale.Window, -- Leave blank if you want automatic scale [PC, Mobile].
	TextSize = 15,
});

-- Set purple theme at startup --
Compkiller:SetTheme("Purple Rose");

-- Global services for compatibility
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

-- Notification --
Notifier.new({
	Title = "Notification",
	Content = "Thank you for use this script!",
	Duration = 10,
	Icon = "rbxassetid://80056814972225"
});

-- Watermark --
local Watermark = Window:Watermark();

Watermark:AddText({
	Icon = "user",
	Text = "4lpaca",
});

Watermark:AddText({
	Icon = "clock",
	Text = Compkiller:GetDate(),
});

local Time = Watermark:AddText({
	Icon = "timer",
	Text = "TIME",
});

task.spawn(function()
	while true do task.wait()
		Time:SetText(Compkiller:GetTimeNow());
	end
end)

Watermark:AddText({
	Icon = "server",
	Text = Compkiller.Version,
});

-- Creating Main Tab Category --
Window:DrawCategory({
	Name = "Main"
});

-- Creating Main Tab --
local MainTab = Window:DrawTab({
	Name = "Main",
	Icon = "home",
	Type = "Single",
	EnableScrolling = true
});

-- Creating Silent Aim Tab --
local SilentAimTab = Window:DrawTab({
	Name = "Silent Aim",
	Icon = "crosshair",
	Type = "Single",
	EnableScrolling = true
});

-- Creating ESP Tab --
local ESPTab = Window:DrawTab({
	Name = "ESP",
	Icon = "eye",
	Type = "Single",
	EnableScrolling = true
});

-- Silent Aim Implementation --
local SilentAimSettings = {
    Enabled = false,
    ToggleKey = "RightAlt",
    TeamCheck = false,
    VisibleCheck = false,
    TargetPart = "HumanoidRootPart",
    SilentAimMethod = "Raycast",
    FOVRadius = 130,
    FOVVisible = false,
    ShowSilentAimTarget = false,
    MouseHitPrediction = false,
    MouseHitPredictionAmount = 0.165,
    HitChance = 100
}

-- Silent Aim Services and Variables (grouped to reduce local count)
local SilentAimVars = {
    Camera = workspace.CurrentCamera,
    Players = game:GetService("Players"),
    RunService = game:GetService("RunService"),
    UserInputService = game:GetService("UserInputService"),
    ValidTargetParts = {"Head", "HumanoidRootPart"},
    PredictionAmount = 0.165
}
SilentAimVars.LocalPlayer = SilentAimVars.Players.LocalPlayer
SilentAimVars.Mouse = SilentAimVars.LocalPlayer:GetMouse()

-- Silent Aim Drawing Objects --
local silent_aim_mouse_box = Drawing.new("Square")
silent_aim_mouse_box.Visible = false
silent_aim_mouse_box.ZIndex = 999
silent_aim_mouse_box.Color = Color3.fromRGB(54, 57, 241)
silent_aim_mouse_box.Thickness = 20
silent_aim_mouse_box.Size = Vector2.new(20, 20)
silent_aim_mouse_box.Filled = true

local silent_aim_fov_circle = Drawing.new("Circle")
silent_aim_fov_circle.Thickness = 1
silent_aim_fov_circle.NumSides = 100
silent_aim_fov_circle.Radius = 130
silent_aim_fov_circle.Filled = false
silent_aim_fov_circle.Visible = false
silent_aim_fov_circle.ZIndex = 999
silent_aim_fov_circle.Transparency = 1
silent_aim_fov_circle.Color = Color3.fromRGB(54, 57, 241)

-- Silent Aim Expected Arguments --
local ExpectedArguments = {
    FindPartOnRayWithIgnoreList = {
        ArgCountRequired = 3,
        Args = {
            "Instance", "Ray", "table", "boolean", "boolean"
        }
    },
    FindPartOnRayWithWhitelist = {
        ArgCountRequired = 3,
        Args = {
            "Instance", "Ray", "table", "boolean"
        }
    },
    FindPartOnRay = {
        ArgCountRequired = 2,
        Args = {
            "Instance", "Ray", "Instance", "boolean", "boolean"
        }
    },
    Raycast = {
        ArgCountRequired = 3,
        Args = {
            "Instance", "Vector3", "Vector3", "RaycastParams"
        }
    }
}

-- Silent Aim Functions --
function SilentAimCalculateChance(Percentage)
    Percentage = math.floor(Percentage)
    local chance = math.floor(Random.new().NextNumber(Random.new(), 0, 1) * 100) / 100
    return chance <= Percentage / 100
end

local function SilentAimGetPositionOnScreen(Vector)
    local Vec3, OnScreen = SilentAimVars.Camera:WorldToScreenPoint(Vector)
    return Vector2.new(Vec3.X, Vec3.Y), OnScreen
end

local function SilentAimValidateArguments(Args, RayMethod)
    local Matches = 0
    if #Args < RayMethod.ArgCountRequired then
        return false
    end
    for Pos, Argument in next, Args do
        if typeof(Argument) == RayMethod.Args[Pos] then
            Matches = Matches + 1
        end
    end
    return Matches >= RayMethod.ArgCountRequired
end

local function SilentAimGetDirection(Origin, Position)
    return (Position - Origin).Unit * 1000
end

local function SilentAimGetMousePosition()
    return SilentAimVars.UserInputService:GetMouseLocation()
end

local function SilentAimIsPlayerVisible(Player)
    local PlayerCharacter = Player.Character
    local LocalPlayerCharacter = SilentAimVars.LocalPlayer.Character

    if not (PlayerCharacter or LocalPlayerCharacter) then return end

    local PlayerRoot = PlayerCharacter:FindFirstChild(SilentAimSettings.TargetPart) or PlayerCharacter:FindFirstChild("HumanoidRootPart")

    if not PlayerRoot then return end

    local CastPoints, IgnoreList = {PlayerRoot.Position, LocalPlayerCharacter, PlayerCharacter}, {LocalPlayerCharacter, PlayerCharacter}
    local ObscuringObjects = #SilentAimVars.Camera:GetPartsObscuringTarget(CastPoints, IgnoreList)

    return ((ObscuringObjects == 0 and true) or (ObscuringObjects > 0 and false))
end

local function SilentAimGetClosestPlayer()
    if not SilentAimSettings.TargetPart then return end
    local Closest
    local DistanceToMouse
    for _, Player in next, SilentAimVars.Players:GetPlayers() do
        if Player == SilentAimVars.LocalPlayer then continue end
        if SilentAimSettings.TeamCheck and Player.Team == SilentAimVars.LocalPlayer.Team then continue end

        local Character = Player.Character
        if not Character then continue end

        if SilentAimSettings.VisibleCheck and not SilentAimIsPlayerVisible(Player) then continue end

        local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
        local Humanoid = Character:FindFirstChild("Humanoid")
        if not HumanoidRootPart or not Humanoid or Humanoid and Humanoid.Health <= 0 then continue end

        local ScreenPosition, OnScreen = SilentAimGetPositionOnScreen(HumanoidRootPart.Position)
        if not OnScreen then continue end

        local Distance = (SilentAimGetMousePosition() - ScreenPosition).Magnitude
        if Distance <= (DistanceToMouse or SilentAimSettings.FOVRadius or 2000) then
            Closest = ((SilentAimSettings.TargetPart == "Random" and Character[SilentAimVars.ValidTargetParts[math.random(1, #SilentAimVars.ValidTargetParts)]]) or Character[SilentAimSettings.TargetPart])
            DistanceToMouse = Distance
        end
    end
    return Closest
end

-- Silent Aim Connection --
local SilentAimConnection = nil

local function StartSilentAim()
    if SilentAimConnection then
        SilentAimConnection:Disconnect()
    end
    
    SilentAimConnection = SilentAimVars.RunService.RenderStepped:Connect(function()
        if SilentAimSettings.ShowSilentAimTarget and SilentAimSettings.Enabled then
            if SilentAimGetClosestPlayer() then
                local Root = SilentAimGetClosestPlayer().Parent.PrimaryPart or SilentAimGetClosestPlayer()
                local RootToViewportPoint, IsOnScreen = SilentAimVars.Camera:WorldToViewportPoint(Root.Position);

                silent_aim_mouse_box.Visible = IsOnScreen
                silent_aim_mouse_box.Position = Vector2.new(RootToViewportPoint.X, RootToViewportPoint.Y)
            else
                silent_aim_mouse_box.Visible = false
                silent_aim_mouse_box.Position = Vector2.new()
            end
        end

        if SilentAimSettings.FOVVisible then
            silent_aim_fov_circle.Visible = SilentAimSettings.FOVVisible
            silent_aim_fov_circle.Position = SilentAimGetMousePosition()
        end
    end)
end

-- Silent Aim Hooks --
local SilentAimOldNamecall = nil
local SilentAimOldIndex = nil

local function SetupSilentAimHooks()
    SilentAimOldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(...)
        local Method = getnamecallmethod()
        local Arguments = {...}
        local self = Arguments[1]
        local chance = SilentAimCalculateChance(SilentAimSettings.HitChance)
        
        if SilentAimSettings.Enabled and self == workspace and not checkcaller() and chance == true then
            if Method == "FindPartOnRayWithIgnoreList" and SilentAimSettings.SilentAimMethod == Method then
                if SilentAimValidateArguments(Arguments, ExpectedArguments.FindPartOnRayWithIgnoreList) then
                    local A_Ray = Arguments[2]
                    local HitPart = SilentAimGetClosestPlayer()
                    if HitPart then
                        local Origin = A_Ray.Origin
                        local Direction = SilentAimGetDirection(Origin, HitPart.Position)
                        Arguments[2] = Ray.new(Origin, Direction)
                        return SilentAimOldNamecall(unpack(Arguments))
                    end
                end
            elseif Method == "FindPartOnRayWithWhitelist" and SilentAimSettings.SilentAimMethod == Method then
                if SilentAimValidateArguments(Arguments, ExpectedArguments.FindPartOnRayWithWhitelist) then
                    local A_Ray = Arguments[2]
                    local HitPart = SilentAimGetClosestPlayer()
                    if HitPart then
                        local Origin = A_Ray.Origin
                        local Direction = SilentAimGetDirection(Origin, HitPart.Position)
                        Arguments[2] = Ray.new(Origin, Direction)
                        return SilentAimOldNamecall(unpack(Arguments))
                    end
                end
            elseif (Method == "FindPartOnRay" or Method == "findPartOnRay") and SilentAimSettings.SilentAimMethod:lower() == Method:lower() then
                if SilentAimValidateArguments(Arguments, ExpectedArguments.FindPartOnRay) then
                    local A_Ray = Arguments[2]
                    local HitPart = SilentAimGetClosestPlayer()
                    if HitPart then
                        local Origin = A_Ray.Origin
                        local Direction = SilentAimGetDirection(Origin, HitPart.Position)
                        Arguments[2] = Ray.new(Origin, Direction)
                        return SilentAimOldNamecall(unpack(Arguments))
                    end
                end
            elseif Method == "Raycast" and SilentAimSettings.SilentAimMethod == Method then
                if SilentAimValidateArguments(Arguments, ExpectedArguments.Raycast) then
                    local A_Origin = Arguments[2]
                    local HitPart = SilentAimGetClosestPlayer()
                    if HitPart then
                        Arguments[3] = SilentAimGetDirection(A_Origin, HitPart.Position)
                        return SilentAimOldNamecall(unpack(Arguments))
                    end
                end
            end
        end
        return SilentAimOldNamecall(...)
    end))

    SilentAimOldIndex = hookmetamethod(game, "__index", newcclosure(function(self, Index)
        if self == SilentAimVars.Mouse and not checkcaller() and SilentAimSettings.Enabled and SilentAimSettings.SilentAimMethod == "Mouse.Hit/Target" and SilentAimGetClosestPlayer() then
            local HitPart = SilentAimGetClosestPlayer()

            if Index == "Target" or Index == "target" then
                return HitPart
            elseif Index == "Hit" or Index == "hit" then
                return ((SilentAimSettings.MouseHitPrediction and (HitPart.CFrame + (HitPart.Velocity * SilentAimVars.PredictionAmount))) or (not SilentAimSettings.MouseHitPrediction and HitPart.CFrame))
            elseif Index == "X" or Index == "x" then
                return self.X
            elseif Index == "Y" or Index == "y" then
                return self.Y
            elseif Index == "UnitRay" then
                return Ray.new(self.Origin, (self.Hit - self.Origin).Unit)
            end
        end

        return SilentAimOldIndex(self, Index)
    end))
end

-- Silent Aim UI --
local SilentAimMainSection = SilentAimTab:DrawSection({
	Name = "Silent Aim Settings",
	Position = 'left'
});

SilentAimMainSection:AddToggle({
	Name = "Enable Silent Aim",
	Flag = "SilentAim_Enabled",
	Default = false,
	Callback = function(value)
		SilentAimSettings.Enabled = value
		if value then
			SetupSilentAimHooks()
			StartSilentAim()
			Notifier.new({
				Title = "Silent Aim",
				Content = "Silent Aim enabled!",
				Duration = 3,
				Icon = "rbxassetid://80056814972225"
			});
		else
			if SilentAimConnection then
				SilentAimConnection:Disconnect()
			end
			silent_aim_mouse_box.Visible = false
			silent_aim_fov_circle.Visible = false
		end
	end,
});

SilentAimMainSection:AddToggle({
	Name = "Team Check",
	Flag = "SilentAim_TeamCheck",
	Default = false,
	Callback = function(value)
		SilentAimSettings.TeamCheck = value
	end,
});

SilentAimMainSection:AddToggle({
	Name = "Visible Check",
	Flag = "SilentAim_VisibleCheck",
	Default = false,
	Callback = function(value)
		SilentAimSettings.VisibleCheck = value
	end,
});

SilentAimMainSection:AddDropdown({
	Name = "Target Part",
	Default = "HumanoidRootPart",
	Flag = "SilentAim_TargetPart",
	Values = {"Head", "HumanoidRootPart", "Random"},
	Callback = function(value)
		SilentAimSettings.TargetPart = value
	end
});

SilentAimMainSection:AddDropdown({
	Name = "Silent Aim Method",
	Default = "Raycast",
	Flag = "SilentAim_Method",
	Values = {"Raycast", "FindPartOnRay", "FindPartOnRayWithWhitelist", "FindPartOnRayWithIgnoreList", "Mouse.Hit/Target"},
	Callback = function(value)
		SilentAimSettings.SilentAimMethod = value
	end
});

SilentAimMainSection:AddSlider({
	Name = "Hit Chance",
	Min = 0,
	Max = 100,
	Default = 100,
	Round = 1,
	Flag = "SilentAim_HitChance",
	Callback = function(value)
		SilentAimSettings.HitChance = value
	end
});

-- FOV Section --
local SilentAimFOVSection = SilentAimTab:DrawSection({
	Name = "Field of View",
	Position = 'right'
});

SilentAimFOVSection:AddToggle({
	Name = "Show FOV Circle",
	Flag = "SilentAim_FOVVisible",
	Default = false,
	Callback = function(value)
		SilentAimSettings.FOVVisible = value
		silent_aim_fov_circle.Visible = value
	end,
});

SilentAimFOVSection:AddSlider({
	Name = "FOV Radius",
	Min = 0,
	Max = 360,
	Default = 130,
	Round = 0,
	Flag = "SilentAim_FOVRadius",
	Callback = function(value)
		SilentAimSettings.FOVRadius = value
		silent_aim_fov_circle.Radius = value
	end
});

SilentAimFOVSection:AddColorPicker({
	Name = "FOV Circle Color",
	Default = Color3.fromRGB(54, 57, 241),
	Flag = "SilentAim_FOVColor",
	Callback = function(value)
		silent_aim_fov_circle.Color = value
	end
});

SilentAimFOVSection:AddToggle({
	Name = "Show Silent Aim Target",
	Flag = "SilentAim_ShowTarget",
	Default = false,
	Callback = function(value)
		SilentAimSettings.ShowSilentAimTarget = value
		if not value then
			silent_aim_mouse_box.Visible = false
		end
	end,
});

SilentAimFOVSection:AddColorPicker({
	Name = "Target Box Color",
	Default = Color3.fromRGB(54, 57, 241),
	Flag = "SilentAim_TargetColor",
	Callback = function(value)
		silent_aim_mouse_box.Color = value
	end
});

-- Prediction Section --
local SilentAimPredictionSection = SilentAimTab:DrawSection({
	Name = "Prediction Settings",
	Position = 'left'
});

SilentAimPredictionSection:AddToggle({
	Name = "Mouse Hit Prediction",
	Flag = "SilentAim_Prediction",
	Default = false,
	Callback = function(value)
		SilentAimSettings.MouseHitPrediction = value
	end,
});

SilentAimPredictionSection:AddSlider({
	Name = "Prediction Amount",
	Min = 0.1,
	Max = 1,
	Default = 0.165,
	Round = 3,
	Flag = "SilentAim_PredictionAmount",
	Callback = function(value)
		SilentAimSettings.MouseHitPredictionAmount = value
		SilentAimVars.PredictionAmount = value
	end
});

SilentAimPredictionSection:AddParagraph({
	Title = "Silent Aim Info",
	Content = "Silent Aim works by redirecting your shots to the nearest target within FOV.\n\nControls: Toggle key is Right Alt (can be changed in keybind settings)\n\nAll silent aim settings are saved to config!"
});

-- Bot Module Integration --
local BotModule = nil
local BotIntegrationSuccess = false

pcall(function()
	BotModule = loadstring(game:HttpGet("https://raw.githubusercontent.com/TawainBailey/Bots/refs/heads/main/Bots"))()
	BotIntegrationSuccess = true
end)

if BotIntegrationSuccess and BotModule then
	-- Create Bot Tab using the module
	pcall(function()
		BotModule.CreateBotTab(Window, Notifier)
	end)
	
	-- Notification for successful bot loading
	Notifier.new({
		Title = "Bot Module",
		Content = "Advanced Bot features loaded successfully!",
		Duration = 5,
		Icon = "rbxassetid://80056814972225"
	});
else
	-- Fallback notification if bot module fails to load
	Notifier.new({
		Title = "Bot Module",
		Content = "Bot module failed to load. Some features may be unavailable.",
		Duration = 5,
		Icon = "rbxassetid://80056814972225"
	});
end

-- ESP Implementation --
local ESPSettings = {
	Enabled = false,
	TeamCheck = false,
	TeamColor = true,
	BoxEnabled = true,
	TracersEnabled = true,
	HealthBarEnabled = true,
	BoxColor = Color3.fromRGB(255, 0, 0),
	TracerColor = Color3.fromRGB(255, 0, 0),
	TracerThickness = 1,
	BoxThickness = 1,
	TracerOrigin = "Bottom", -- Middle or Bottom
	TracerFollowMouse = false,
	TeamCheckGreen = Color3.fromRGB(0, 255, 0),
	TeamCheckRed = Color3.fromRGB(255, 0, 0)
}

-- ESP Variables (grouped to reduce local count)
local ESPVars = {
	Players = game:GetService("Players"),
	Camera = workspace.CurrentCamera,
	RunService = game:GetService("RunService")
}
ESPVars.LocalPlayer = ESPVars.Players.LocalPlayer
ESPVars.Mouse = ESPVars.LocalPlayer:GetMouse()

-- ESP Functions --
local function NewQuad(thickness, color)
	local quad = Drawing.new("Quad")
	quad.Visible = false
	quad.PointA = Vector2.new(0,0)
	quad.PointB = Vector2.new(0,0)
	quad.PointC = Vector2.new(0,0)
	quad.PointD = Vector2.new(0,0)
	quad.Color = color
	quad.Filled = false
	quad.Thickness = thickness
	quad.Transparency = 1
	return quad
end

local function NewLine(thickness, color)
	local line = Drawing.new("Line")
	line.Visible = false
	line.From = Vector2.new(0, 0)
	line.To = Vector2.new(0, 0)
	line.Color = color 
	line.Thickness = thickness
	line.Transparency = 1
	return line
end

local function ESPVisibility(state, lib)
	for u, x in pairs(lib) do
		x.Visible = state
	end
end

local function ToColor3(col)
	local r = col.r
	local g = col.g
	local b = col.b
	return Color3.new(r,g,b)
end

local black = Color3.fromRGB(0, 0, 0)

local function ESP(plr)
	local library = {
		blacktracer = NewLine(ESPSettings.TracerThickness*2, black),
		tracer = NewLine(ESPSettings.TracerThickness, ESPSettings.TracerColor),
		black = NewQuad(ESPSettings.BoxThickness*2, black),
		box = NewQuad(ESPSettings.BoxThickness, ESPSettings.BoxColor),
		healthbar = NewLine(3, black),
		greenhealth = NewLine(1.5, black)
	}

	local function Colorize(color)
		for u, x in pairs(library) do
			if x ~= library.healthbar and x ~= library.greenhealth and x ~= library.blacktracer and x ~= library.black then
				x.Color = color
			end
		end
	end

	local function Updater()
		local connection
		connection = ESPVars.RunService.RenderStepped:Connect(function()
			if not ESPSettings.Enabled then
				ESPVisibility(false, library)
				return
			end
			
			if plr.Character ~= nil and plr.Character:FindFirstChild("Humanoid") ~= nil and plr.Character:FindFirstChild("HumanoidRootPart") ~= nil and plr.Character.Humanoid.Health > 0 and plr.Character:FindFirstChild("Head") ~= nil then
				local HumPos, OnScreen = ESPVars.Camera:WorldToViewportPoint(plr.Character.HumanoidRootPart.Position)
				if OnScreen then
					local head = ESPVars.Camera:WorldToViewportPoint(plr.Character.Head.Position)
					local DistanceY = math.clamp((Vector2.new(head.X, head.Y) - Vector2.new(HumPos.X, HumPos.Y)).magnitude, 2, math.huge)
					
					local function Size(item)
						item.PointA = Vector2.new(HumPos.X + DistanceY, HumPos.Y - DistanceY*2)
						item.PointB = Vector2.new(HumPos.X - DistanceY, HumPos.Y - DistanceY*2)
						item.PointC = Vector2.new(HumPos.X - DistanceY, HumPos.Y + DistanceY*2)
						item.PointD = Vector2.new(HumPos.X + DistanceY, HumPos.Y + DistanceY*2)
					end
					
					-- Box ESP
					if ESPSettings.BoxEnabled then
						Size(library.box)
						Size(library.black)
						library.box.Visible = true
						library.black.Visible = true
					else
						library.box.Visible = false
						library.black.Visible = false
					end

					-- Tracer ESP
					if ESPSettings.TracersEnabled then
						if ESPSettings.TracerOrigin == "Middle" then
							library.tracer.From = ESPVars.Camera.ViewportSize*0.5
							library.blacktracer.From = ESPVars.Camera.ViewportSize*0.5
						elseif ESPSettings.TracerOrigin == "Bottom" then
							library.tracer.From = Vector2.new(ESPVars.Camera.ViewportSize.X*0.5, ESPVars.Camera.ViewportSize.Y) 
							library.blacktracer.From = Vector2.new(ESPVars.Camera.ViewportSize.X*0.5, ESPVars.Camera.ViewportSize.Y)
						end
						if ESPSettings.TracerFollowMouse then
							library.tracer.From = Vector2.new(ESPVars.Mouse.X, ESPVars.Mouse.Y+36)
							library.blacktracer.From = Vector2.new(ESPVars.Mouse.X, ESPVars.Mouse.Y+36)
						end
						library.tracer.To = Vector2.new(HumPos.X, HumPos.Y + DistanceY*2)
						library.blacktracer.To = Vector2.new(HumPos.X, HumPos.Y + DistanceY*2)
						library.tracer.Visible = true
						library.blacktracer.Visible = true
					else 
						library.tracer.Visible = false
						library.blacktracer.Visible = false
					end

					-- Health Bar ESP
					if ESPSettings.HealthBarEnabled then
						local d = (Vector2.new(HumPos.X - DistanceY, HumPos.Y - DistanceY*2) - Vector2.new(HumPos.X - DistanceY, HumPos.Y + DistanceY*2)).magnitude 
						local healthoffset = plr.Character.Humanoid.Health/plr.Character.Humanoid.MaxHealth * d

						library.greenhealth.From = Vector2.new(HumPos.X - DistanceY - 4, HumPos.Y + DistanceY*2)
						library.greenhealth.To = Vector2.new(HumPos.X - DistanceY - 4, HumPos.Y + DistanceY*2 - healthoffset)

						library.healthbar.From = Vector2.new(HumPos.X - DistanceY - 4, HumPos.Y + DistanceY*2)
						library.healthbar.To = Vector2.new(HumPos.X - DistanceY - 4, HumPos.Y - DistanceY*2)

						local green = Color3.fromRGB(0, 255, 0)
						local red = Color3.fromRGB(255, 0, 0)

						library.greenhealth.Color = red:lerp(green, plr.Character.Humanoid.Health/plr.Character.Humanoid.MaxHealth)
						library.healthbar.Visible = true
						library.greenhealth.Visible = true
					else
						library.healthbar.Visible = false
						library.greenhealth.Visible = false
					end

					-- Team/Color checks
					if ESPSettings.TeamCheck then
						if plr.TeamColor == ESPVars.LocalPlayer.TeamColor then
							Colorize(ESPSettings.TeamCheckGreen)
						else 
							Colorize(ESPSettings.TeamCheckRed)
						end
					else 
						library.tracer.Color = ESPSettings.TracerColor
						library.box.Color = ESPSettings.BoxColor
					end
					
					if ESPSettings.TeamColor == true then
						Colorize(plr.TeamColor.Color)
					end
				else 
					ESPVisibility(false, library)
				end
			else 
				ESPVisibility(false, library)
				if ESPVars.Players:FindFirstChild(plr.Name) == nil then
					connection:Disconnect()
				end
			end
		end)
	end
	coroutine.wrap(Updater)()
end

-- Initialize ESP for existing players
local function InitializeESP()
	for i, v in pairs(ESPVars.Players:GetPlayers()) do
		if v.Name ~= ESPVars.LocalPlayer.Name then
			coroutine.wrap(ESP)(v)
		end
	end

	ESPVars.Players.PlayerAdded:Connect(function(newplr)
		if newplr.Name ~= ESPVars.LocalPlayer.Name then
			coroutine.wrap(ESP)(newplr)
		end
	end)
end

-- ESP UI --
local ESPMainSection = ESPTab:DrawSection({
	Name = "ESP Settings",
	Position = 'left'
});

ESPMainSection:AddToggle({
	Name = "Enable ESP",
	Flag = "ESP_Enabled",
	Default = false,
	Callback = function(value)
		ESPSettings.Enabled = value
		if value then
			InitializeESP()
			Notifier.new({
				Title = "ESP",
				Content = "ESP enabled!",
				Duration = 3,
				Icon = "rbxassetid://80056814972225"
			});
		end
	end,
});

ESPMainSection:AddToggle({
	Name = "Team Check",
	Flag = "ESP_TeamCheck",
	Default = false,
	Callback = function(value)
		ESPSettings.TeamCheck = value
	end,
});

ESPMainSection:AddToggle({
	Name = "Team Color",
	Flag = "ESP_TeamColor",
	Default = true,
	Callback = function(value)
		ESPSettings.TeamColor = value
	end,
});

ESPMainSection:AddToggle({
	Name = "Box ESP",
	Flag = "ESP_BoxEnabled",
	Default = true,
	Callback = function(value)
		ESPSettings.BoxEnabled = value
	end,
});

ESPMainSection:AddToggle({
	Name = "Tracers",
	Flag = "ESP_TracersEnabled",
	Default = true,
	Callback = function(value)
		ESPSettings.TracersEnabled = value
	end,
});

ESPMainSection:AddToggle({
	Name = "Health Bar",
	Flag = "ESP_HealthBarEnabled",
	Default = true,
	Callback = function(value)
		ESPSettings.HealthBarEnabled = value
	end,
});

-- ESP Appearance Section --
local ESPAppearanceSection = ESPTab:DrawSection({
	Name = "Appearance",
	Position = 'right'
});

ESPAppearanceSection:AddColorPicker({
	Name = "Box Color",
	Default = Color3.fromRGB(255, 0, 0),
	Flag = "ESP_BoxColor",
	Callback = function(value)
		ESPSettings.BoxColor = value
	end
});

ESPAppearanceSection:AddColorPicker({
	Name = "Tracer Color",
	Default = Color3.fromRGB(255, 0, 0),
	Flag = "ESP_TracerColor",
	Callback = function(value)
		ESPSettings.TracerColor = value
	end
});

ESPAppearanceSection:AddSlider({
	Name = "Box Thickness",
	Min = 1,
	Max = 5,
	Default = 1,
	Round = 0,
	Flag = "ESP_BoxThickness",
	Callback = function(value)
		ESPSettings.BoxThickness = value
	end
});

ESPAppearanceSection:AddSlider({
	Name = "Tracer Thickness",
	Min = 1,
	Max = 5,
	Default = 1,
	Round = 0,
	Flag = "ESP_TracerThickness",
	Callback = function(value)
		ESPSettings.TracerThickness = value
	end
});

ESPAppearanceSection:AddDropdown({
	Name = "Tracer Origin",
	Default = "Bottom",
	Flag = "ESP_TracerOrigin",
	Values = {"Bottom", "Middle"},
	Callback = function(value)
		ESPSettings.TracerOrigin = value
	end
});

ESPAppearanceSection:AddToggle({
	Name = "Tracer Follow Mouse",
	Flag = "ESP_TracerFollowMouse",
	Default = false,
	Callback = function(value)
		ESPSettings.TracerFollowMouse = value
	end,
});

-- Team Colors Section --
local ESPTeamSection = ESPTab:DrawSection({
	Name = "Team Colors",
	Position = 'left'
});

ESPTeamSection:AddColorPicker({
	Name = "Friendly Color",
	Default = Color3.fromRGB(0, 255, 0),
	Flag = "ESP_TeamCheckGreen",
	Callback = function(value)
		ESPSettings.TeamCheckGreen = value
	end
});

ESPTeamSection:AddColorPicker({
	Name = "Enemy Color",
	Default = Color3.fromRGB(255, 0, 0),
	Flag = "ESP_TeamCheckRed",
	Callback = function(value)
		ESPSettings.TeamCheckRed = value
	end
});

ESPTeamSection:AddParagraph({
	Title = "ESP Info",
	Content = "ESP shows player information through walls.\n\nFeatures:\n- Box ESP around players\n- Tracers pointing to players\n- Health bars showing HP\n- Team color support\n\nAll ESP settings are saved to config!"
});

-- Radar Implementation --
local RadarSettings = {
	Enabled = false,
	Position = Vector2.new(200, 200),
	Radius = 100,
	Scale = 1,
	RadarBack = Color3.fromRGB(10, 10, 10),
	RadarBorder = Color3.fromRGB(75, 75, 75),
	LocalPlayerDot = Color3.fromRGB(255, 255, 255),
	PlayerDot = Color3.fromRGB(60, 170, 255),
	Team = Color3.fromRGB(0, 255, 0),
	Enemy = Color3.fromRGB(255, 0, 0),
	HealthColor = true,
	TeamCheck = true
}

-- Radar Variables --
local RadarPlayers = game:GetService("Players")
local RadarPlayer = RadarPlayers.LocalPlayer
local RadarMouse = RadarPlayer:GetMouse()
local RadarCamera = workspace.CurrentCamera
local RadarRS = game:GetService("RunService")
local RadarUIS = game:GetService("UserInputService")

-- LerpColor Module (simple implementation)
local function LerpColor(from, to)
	return function(alpha)
		return Color3.new(
			from.R + (to.R - from.R) * alpha,
			from.G + (to.G - from.G) * alpha,
			from.B + (to.B - from.B) * alpha
		)
	end
end

local HealthBarLerp = LerpColor(Color3.fromRGB(255, 0, 0), Color3.fromRGB(0, 255, 0))

-- Radar Drawing Functions --
local function NewRadarCircle(Transparency, Color, Radius, Filled, Thickness)
	local c = Drawing.new("Circle")
	c.Transparency = Transparency
	c.Color = Color
	c.Visible = false
	c.Thickness = Thickness
	c.Position = Vector2.new(0, 0)
	c.Radius = Radius
	c.NumSides = math.clamp(Radius*55/100, 10, 75)
	c.Filled = Filled
	return c
end

local RadarBackground = NewRadarCircle(0.9, RadarSettings.RadarBack, RadarSettings.Radius, true, 1)
local RadarBorder = NewRadarCircle(0.75, RadarSettings.RadarBorder, RadarSettings.Radius, false, 3)
local LocalPlayerDot = nil
local RadarConnections = {}
local PlayerDots = {}

local function GetRelative(pos)
	local char = RadarPlayer.Character
	if char ~= nil and char.PrimaryPart ~= nil then
		local pmpart = char.PrimaryPart
		local camerapos = Vector3.new(RadarCamera.CFrame.Position.X, pmpart.Position.Y, RadarCamera.CFrame.Position.Z)
		local newcf = CFrame.new(pmpart.Position, camerapos)
		local r = newcf:PointToObjectSpace(pos)
		return r.X, r.Z
	else
		return 0, 0
	end
end

local function NewLocalDot()
	local d = Drawing.new("Triangle")
	d.Visible = false
	d.Thickness = 1
	d.Filled = true
	d.Color = RadarSettings.LocalPlayerDot
	d.PointA = RadarSettings.Position + Vector2.new(0, -6)
	d.PointB = RadarSettings.Position + Vector2.new(-3, 6)
	d.PointC = RadarSettings.Position + Vector2.new(3, 6)
	return d
end

local function PlaceRadarDot(plr)
	local PlayerDot = NewRadarCircle(1, RadarSettings.PlayerDot, 3, true, 1)
	PlayerDots[plr.Name] = PlayerDot

	local function Update()
		local connection
		connection = RadarRS.RenderStepped:Connect(function()
			if not RadarSettings.Enabled then
				PlayerDot.Visible = false
				return
			end
			
			local char = plr.Character
			if char and char:FindFirstChildOfClass("Humanoid") and char.PrimaryPart ~= nil and char:FindFirstChildOfClass("Humanoid").Health > 0 then
				local hum = char:FindFirstChildOfClass("Humanoid")
				local scale = RadarSettings.Scale
				local relx, rely = GetRelative(char.PrimaryPart.Position)
				local newpos = RadarSettings.Position - Vector2.new(relx * scale, rely * scale) 
				
				if (newpos - RadarSettings.Position).magnitude < RadarSettings.Radius-2 then 
					PlayerDot.Radius = 3   
					PlayerDot.Position = newpos
					PlayerDot.Visible = true
				else 
					local dist = (RadarSettings.Position - newpos).magnitude
					local calc = (RadarSettings.Position - newpos).unit * (dist - RadarSettings.Radius)
					local inside = Vector2.new(newpos.X + calc.X, newpos.Y + calc.Y)
					PlayerDot.Radius = 2
					PlayerDot.Position = inside
					PlayerDot.Visible = true
				end

				PlayerDot.Color = RadarSettings.PlayerDot
				if RadarSettings.TeamCheck then
					if plr.TeamColor == RadarPlayer.TeamColor then
						PlayerDot.Color = RadarSettings.Team
					else
						PlayerDot.Color = RadarSettings.Enemy
					end
				end

				if RadarSettings.HealthColor then
					PlayerDot.Color = HealthBarLerp(hum.Health / hum.MaxHealth)
				end
			else 
				PlayerDot.Visible = false
				if RadarPlayers:FindFirstChild(plr.Name) == nil then
					PlayerDot:Remove()
					PlayerDots[plr.Name] = nil
					connection:Disconnect()
				end
			end
		end)
		RadarConnections[plr.Name] = connection
	end
	coroutine.wrap(Update)()
end

local function InitializeRadar()
	-- Create radar elements
	RadarBackground.Visible = RadarSettings.Enabled
	RadarBackground.Position = RadarSettings.Position
	
	RadarBorder.Visible = RadarSettings.Enabled
	RadarBorder.Position = RadarSettings.Position
	
	if LocalPlayerDot then
		LocalPlayerDot:Remove()
	end
	LocalPlayerDot = NewLocalDot()
	LocalPlayerDot.Visible = RadarSettings.Enabled

	-- Add existing players
	for _, v in pairs(RadarPlayers:GetChildren()) do
		if v.Name ~= RadarPlayer.Name then
			PlaceRadarDot(v)
		end
	end

	-- Handle new players
	RadarConnections.PlayerAdded = RadarPlayers.PlayerAdded:Connect(function(v)
		if v.Name ~= RadarPlayer.Name then
			PlaceRadarDot(v)
		end
		if LocalPlayerDot then
			LocalPlayerDot:Remove()
		end
		LocalPlayerDot = NewLocalDot()
		LocalPlayerDot.Visible = RadarSettings.Enabled
	end)

	-- Main radar update loop
	RadarConnections.MainLoop = RadarRS.RenderStepped:Connect(function()
		if not RadarSettings.Enabled then
			RadarBackground.Visible = false
			RadarBorder.Visible = false
			if LocalPlayerDot then
				LocalPlayerDot.Visible = false
			end
			return
		end
		
		-- Update radar background and border
		RadarBackground.Visible = true
		RadarBackground.Position = RadarSettings.Position
		RadarBackground.Radius = RadarSettings.Radius
		RadarBackground.Color = RadarSettings.RadarBack

		RadarBorder.Visible = true
		RadarBorder.Position = RadarSettings.Position
		RadarBorder.Radius = RadarSettings.Radius
		RadarBorder.Color = RadarSettings.RadarBorder
		
		-- Update local player dot
		if LocalPlayerDot then
			LocalPlayerDot.Visible = true
			LocalPlayerDot.Color = RadarSettings.LocalPlayerDot
			LocalPlayerDot.PointA = RadarSettings.Position + Vector2.new(0, -6)
			LocalPlayerDot.PointB = RadarSettings.Position + Vector2.new(-3, 6)
			LocalPlayerDot.PointC = RadarSettings.Position + Vector2.new(3, 6)
		end
	end)

	-- Draggable functionality
	local inset = game:GetService("GuiService"):GetGuiInset()
	local dragging = false
	local offset = Vector2.new(0, 0)
	
	RadarConnections.InputBegan = RadarUIS.InputBegan:Connect(function(input)
		if RadarSettings.Enabled and input.UserInputType == Enum.UserInputType.MouseButton1 and (Vector2.new(RadarMouse.X, RadarMouse.Y + inset.Y) - RadarSettings.Position).magnitude < RadarSettings.Radius then
			offset = RadarSettings.Position - Vector2.new(RadarMouse.X, RadarMouse.Y)
			dragging = true
		end
	end)

	RadarConnections.InputEnded = RadarUIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end)

	RadarConnections.DragLoop = RadarRS.RenderStepped:Connect(function()
		if dragging and RadarSettings.Enabled then
			RadarSettings.Position = Vector2.new(RadarMouse.X, RadarMouse.Y) + offset
		end
	end)
end

local function CleanupRadar()
	-- Disconnect all connections
	for name, connection in pairs(RadarConnections) do
		if connection then
			connection:Disconnect()
		end
	end
	RadarConnections = {}
	
	-- Remove all drawing objects
	if RadarBackground then
		RadarBackground.Visible = false
	end
	if RadarBorder then
		RadarBorder.Visible = false
	end
	if LocalPlayerDot then
		LocalPlayerDot.Visible = false
	end
	
	-- Remove player dots
	for name, dot in pairs(PlayerDots) do
		if dot then
			dot:Remove()
		end
	end
	PlayerDots = {}
end

-- Radar UI Section --
local RadarSection = ESPTab:DrawSection({
	Name = "Radar Settings",
	Position = 'right'
});

RadarSection:AddToggle({
	Name = "Enable Radar",
	Flag = "Radar_Enabled",
	Default = false,
	Callback = function(value)
		RadarSettings.Enabled = value
		if value then
			InitializeRadar()
			Notifier.new({
				Title = "Radar",
				Content = "Radar enabled! Drag the radar to move it.",
				Duration = 3,
				Icon = "rbxassetid://80056814972225"
			});
		else
			CleanupRadar()
		end
	end,
});

RadarSection:AddToggle({
	Name = "Team Check",
	Flag = "Radar_TeamCheck",
	Default = true,
	Callback = function(value)
		RadarSettings.TeamCheck = value
	end,
});

RadarSection:AddToggle({
	Name = "Health Color",
	Flag = "Radar_HealthColor",
	Default = true,
	Callback = function(value)
		RadarSettings.HealthColor = value
	end,
});

RadarSection:AddSlider({
	Name = "Radar Size",
	Min = 50,
	Max = 200,
	Default = 100,
	Round = 0,
	Flag = "Radar_Radius",
	Callback = function(value)
		RadarSettings.Radius = value
	end
});

RadarSection:AddSlider({
	Name = "Radar Scale",
	Min = 0.5,
	Max = 3,
	Default = 1,
	Round = 1,
	Flag = "Radar_Scale",
	Callback = function(value)
		RadarSettings.Scale = value
	end
});

-- Radar Colors Section --
local RadarColorsSection = ESPTab:DrawSection({
	Name = "Radar Colors",
	Position = 'right'
});

RadarColorsSection:AddColorPicker({
	Name = "Background Color",
	Default = Color3.fromRGB(10, 10, 10),
	Flag = "Radar_BackColor",
	Callback = function(value)
		RadarSettings.RadarBack = value
	end
});

RadarColorsSection:AddColorPicker({
	Name = "Border Color",
	Default = Color3.fromRGB(75, 75, 75),
	Flag = "Radar_BorderColor",
	Callback = function(value)
		RadarSettings.RadarBorder = value
	end
});

RadarColorsSection:AddColorPicker({
	Name = "Local Player Color",
	Default = Color3.fromRGB(255, 255, 255),
	Flag = "Radar_LocalColor",
	Callback = function(value)
		RadarSettings.LocalPlayerDot = value
	end
});

RadarColorsSection:AddColorPicker({
	Name = "Player Dot Color",
	Default = Color3.fromRGB(60, 170, 255),
	Flag = "Radar_PlayerColor",
	Callback = function(value)
		RadarSettings.PlayerDot = value
	end
});

RadarColorsSection:AddColorPicker({
	Name = "Team Color",
	Default = Color3.fromRGB(0, 255, 0),
	Flag = "Radar_TeamColor",
	Callback = function(value)
		RadarSettings.Team = value
	end
});

RadarColorsSection:AddColorPicker({
	Name = "Enemy Color",
	Default = Color3.fromRGB(255, 0, 0),
	Flag = "Radar_EnemyColor",
	Callback = function(value)
		RadarSettings.Enemy = value
	end
});

RadarColorsSection:AddParagraph({
	Title = "Radar Info",
	Content = "Radar shows a minimap with player positions.\n\nFeatures:\n- Shows all players as dots\n- Health-based coloring\n- Team-based coloring\n- Draggable radar\n- Adjustable size and scale\n\nClick and drag the radar to move it!"
});

-- Off-Screen Arrows Implementation --
local ArrowSettings = {
	Enabled = false,
	DistFromCenter = 80,
	TriangleHeight = 16,
	TriangleWidth = 16,
	TriangleFilled = true,
	TriangleTransparency = 0,
	TriangleThickness = 1,
	TriangleColor = Color3.fromRGB(255, 255, 255),
	AntiAliasing = false,
	TeamCheck = false,
	TeamColorEnabled = false,
	FriendlyColor = Color3.fromRGB(0, 255, 0),
	EnemyColor = Color3.fromRGB(255, 0, 0)
}

-- Arrow Variables --
local ArrowPlayers = game:GetService("Players")
local ArrowPlayer = ArrowPlayers.LocalPlayer
local ArrowCamera = workspace.CurrentCamera
local ArrowRS = game:GetService("RunService")
local ArrowConnections = {}
local PlayerArrows = {}

-- Arrow Functions --
local function GetRelativeArrow(pos, char)
	if not char then return Vector2.new(0,0) end

	local rootP = char.PrimaryPart.Position
	local camP = ArrowCamera.CFrame.Position
	local relative = CFrame.new(Vector3.new(rootP.X, camP.Y, rootP.Z), camP):PointToObjectSpace(pos)

	return Vector2.new(relative.X, relative.Z)
end

local function RelativeToCenter(v)
	return ArrowCamera.ViewportSize/2 - v
end

local function RotateVector(v, a)
	a = math.rad(a)
	local x = v.X * math.cos(a) - v.Y * math.sin(a)
	local y = v.X * math.sin(a) + v.Y * math.cos(a)

	return Vector2.new(x, y)
end

local function DrawTriangleArrow(color)
	local l = Drawing.new("Triangle")
	l.Visible = false
	l.Color = color
	l.Filled = ArrowSettings.TriangleFilled
	l.Thickness = ArrowSettings.TriangleThickness
	l.Transparency = 1-ArrowSettings.TriangleTransparency
	return l
end

local function AntiAlias(v)
	if (not ArrowSettings.AntiAliasing) then return v end
	return Vector2.new(math.round(v.X), math.round(v.Y))
end

local function ShowArrow(PLAYER)
	local Arrow = DrawTriangleArrow(ArrowSettings.TriangleColor)
	PlayerArrows[PLAYER.Name] = Arrow

	local function Update()
		local connection
		connection = ArrowRS.RenderStepped:Connect(function()
			if not ArrowSettings.Enabled then
				Arrow.Visible = false
				return
			end
			
			if PLAYER and PLAYER.Character then
				local CHAR = PLAYER.Character
				local HUM = CHAR:FindFirstChildOfClass("Humanoid")

				if HUM and CHAR.PrimaryPart ~= nil and HUM.Health > 0 then
					-- Team check
					if ArrowSettings.TeamCheck and PLAYER.TeamColor == ArrowPlayer.TeamColor then
						Arrow.Visible = false
						return
					end
					
					local _,vis = ArrowCamera:WorldToViewportPoint(CHAR.PrimaryPart.Position)
					if vis == false then
						local rel = GetRelativeArrow(CHAR.PrimaryPart.Position, ArrowPlayer.Character)
						local direction = rel.Unit

						local base = direction * ArrowSettings.DistFromCenter
						local sideLength = ArrowSettings.TriangleWidth/2
						local baseL = base + RotateVector(direction, 90) * sideLength
						local baseR = base + RotateVector(direction, -90) * sideLength

						local tip = direction * (ArrowSettings.DistFromCenter + ArrowSettings.TriangleHeight)
						
						Arrow.PointA = AntiAlias(RelativeToCenter(baseL))
						Arrow.PointB = AntiAlias(RelativeToCenter(baseR))
						Arrow.PointC = AntiAlias(RelativeToCenter(tip))

						-- Set arrow color based on settings
						local arrowColor = ArrowSettings.TriangleColor
						if ArrowSettings.TeamColorEnabled then
							arrowColor = PLAYER.TeamColor.Color
						elseif ArrowSettings.TeamCheck then
							if PLAYER.TeamColor == ArrowPlayer.TeamColor then
								arrowColor = ArrowSettings.FriendlyColor
							else
								arrowColor = ArrowSettings.EnemyColor
							end
						end
						Arrow.Color = arrowColor

						Arrow.Visible = true
					else 
						Arrow.Visible = false 
					end
				else 
					Arrow.Visible = false 
				end
			else 
				Arrow.Visible = false

				if not PLAYER or not PLAYER.Parent then
					Arrow:Remove()
					PlayerArrows[PLAYER.Name] = nil
					connection:Disconnect()
				end
			end
		end)
		ArrowConnections[PLAYER.Name] = connection
	end

	coroutine.wrap(Update)()
end

local function InitializeArrows()
	-- Add existing players
	for _,v in pairs(ArrowPlayers:GetChildren()) do
		if v.Name ~= ArrowPlayer.Name then
			ShowArrow(v)
		end
	end

	-- Handle new players
	ArrowConnections.PlayerAdded = ArrowPlayers.PlayerAdded:Connect(function(v)
		if v.Name ~= ArrowPlayer.Name then
			ShowArrow(v)
		end
	end)
end

local function CleanupArrows()
	-- Disconnect all connections
	for name, connection in pairs(ArrowConnections) do
		if connection then
			connection:Disconnect()
		end
	end
	ArrowConnections = {}
	
	-- Remove all arrows
	for name, arrow in pairs(PlayerArrows) do
		if arrow then
			arrow:Remove()
		end
	end
	PlayerArrows = {}
end

-- Arrows UI Section --
local ArrowsSection = ESPTab:DrawSection({
	Name = "Off-Screen Arrows",
	Position = 'left'
});

ArrowsSection:AddToggle({
	Name = "Enable Arrows",
	Flag = "Arrows_Enabled",
	Default = false,
	Callback = function(value)
		ArrowSettings.Enabled = value
		if value then
			InitializeArrows()
			Notifier.new({
				Title = "Off-Screen Arrows",
				Content = "Off-screen arrows enabled!",
				Duration = 3,
				Icon = "rbxassetid://80056814972225"
			});
		else
			CleanupArrows()
		end
	end,
});

ArrowsSection:AddToggle({
	Name = "Team Check",
	Flag = "Arrows_TeamCheck",
	Default = false,
	Callback = function(value)
		ArrowSettings.TeamCheck = value
	end,
});

ArrowsSection:AddToggle({
	Name = "Team Color",
	Flag = "Arrows_TeamColor",
	Default = false,
	Callback = function(value)
		ArrowSettings.TeamColorEnabled = value
	end,
});

ArrowsSection:AddToggle({
	Name = "Filled Arrows",
	Flag = "Arrows_Filled",
	Default = true,
	Callback = function(value)
		ArrowSettings.TriangleFilled = value
	end,
});

ArrowsSection:AddToggle({
	Name = "Anti-Aliasing",
	Flag = "Arrows_AntiAliasing",
	Default = false,
	Callback = function(value)
		ArrowSettings.AntiAliasing = value
	end,
});

-- Arrow Appearance Section --
local ArrowAppearanceSection = ESPTab:DrawSection({
	Name = "Arrow Appearance",
	Position = 'right'
});

ArrowAppearanceSection:AddSlider({
	Name = "Distance from Center",
	Min = 50,
	Max = 200,
	Default = 80,
	Round = 0,
	Flag = "Arrows_Distance",
	Callback = function(value)
		ArrowSettings.DistFromCenter = value
	end
});

ArrowAppearanceSection:AddSlider({
	Name = "Arrow Height",
	Min = 8,
	Max = 32,
	Default = 16,
	Round = 0,
	Flag = "Arrows_Height",
	Callback = function(value)
		ArrowSettings.TriangleHeight = value
	end
});

ArrowAppearanceSection:AddSlider({
	Name = "Arrow Width",
	Min = 8,
	Max = 32,
	Default = 16,
	Round = 0,
	Flag = "Arrows_Width",
	Callback = function(value)
		ArrowSettings.TriangleWidth = value
	end
});

ArrowAppearanceSection:AddSlider({
	Name = "Arrow Thickness",
	Min = 1,
	Max = 5,
	Default = 1,
	Round = 0,
	Flag = "Arrows_Thickness",
	Callback = function(value)
		ArrowSettings.TriangleThickness = value
	end
});

ArrowAppearanceSection:AddSlider({
	Name = "Transparency",
	Min = 0,
	Max = 1,
	Default = 0,
	Round = 2,
	Flag = "Arrows_Transparency",
	Callback = function(value)
		ArrowSettings.TriangleTransparency = value
	end
});

-- Arrow Colors Section --
local ArrowColorsSection = ESPTab:DrawSection({
	Name = "Arrow Colors",
	Position = 'right'
});

ArrowColorsSection:AddColorPicker({
	Name = "Arrow Color",
	Default = Color3.fromRGB(255, 255, 255),
	Flag = "Arrows_Color",
	Callback = function(value)
		ArrowSettings.TriangleColor = value
	end
});

ArrowColorsSection:AddColorPicker({
	Name = "Friendly Color",
	Default = Color3.fromRGB(0, 255, 0),
	Flag = "Arrows_FriendlyColor",
	Callback = function(value)
		ArrowSettings.FriendlyColor = value
	end
});

ArrowColorsSection:AddColorPicker({
	Name = "Enemy Color",
	Default = Color3.fromRGB(255, 0, 0),
	Flag = "Arrows_EnemyColor",
	Callback = function(value)
		ArrowSettings.EnemyColor = value
	end
});

ArrowColorsSection:AddParagraph({
	Title = "Arrow Info",
	Content = "Off-screen arrows point to players outside your view.\n\nFeatures:\n- Points to off-screen players\n- Team-based coloring\n- Customizable size and appearance\n- Anti-aliasing support\n\nArrows only appear when players are not visible on screen!"
});

-- 3D Line ESP Implementation --
local LineESPSettings = {
	Enabled = false,
	Color = Color3.fromRGB(255, 203, 138),
	Thickness = 1,
	Transparency = 1,
	AutoThickness = true,
	Length = 15,
	Smoothness = 0.2,
	TeamCheck = false,
	TeamColor = false,
	FriendlyColor = Color3.fromRGB(0, 255, 0),
	EnemyColor = Color3.fromRGB(255, 0, 0)
}

-- Line ESP Variables --
local LineESPPlayers = game:GetService("Players")
local LineESPPlayer = LineESPPlayers.LocalPlayer
local LineESPCamera = workspace.CurrentCamera
local LineESPRS = game:GetService("RunService")
local LineESPConnections = {}
local PlayerLines = {}

-- Line ESP Functions --
local function CreateLine(color)
	local line = Drawing.new("Line")
	line.Visible = false
	line.From = Vector2.new(0, 0)
	line.To = Vector2.new(0, 0)
	line.Color = color
	line.Thickness = LineESPSettings.Thickness
	line.Transparency = LineESPSettings.Transparency
	return line
end

local function LineESP(plr)
	local line = CreateLine(LineESPSettings.Color)
	PlayerLines[plr.Name] = line

	local function Updater()
		local connection
		connection = LineESPRS.RenderStepped:Connect(function()
			if not LineESPSettings.Enabled then
				line.Visible = false
				return
			end
			
			if plr.Character ~= nil and plr.Character:FindFirstChild("Humanoid") ~= nil and plr.Character:FindFirstChild("HumanoidRootPart") ~= nil and plr.Character.Humanoid.Health > 0 and plr.Character:FindFirstChild("Head") ~= nil then
				-- Team check
				if LineESPSettings.TeamCheck and plr.TeamColor == LineESPPlayer.TeamColor then
					line.Visible = false
					return
				end
				
				local headpos, OnScreen = LineESPCamera:WorldToViewportPoint(plr.Character.Head.Position)
				if OnScreen then
					local offsetCFrame = CFrame.new(0, 0, -LineESPSettings.Length)
					local check = false
					line.From = Vector2.new(headpos.X, headpos.Y)
					
					-- Auto thickness based on distance
					if LineESPSettings.AutoThickness then
						local distance = (LineESPPlayer.Character.HumanoidRootPart.Position - plr.Character.HumanoidRootPart.Position).magnitude
						local value = math.clamp(1/distance*100, 0.1, 3)
						line.Thickness = value
					else
						line.Thickness = LineESPSettings.Thickness
					end
					
					-- Set line color based on settings
					local lineColor = LineESPSettings.Color
					if LineESPSettings.TeamColor then
						lineColor = plr.TeamColor.Color
					elseif LineESPSettings.TeamCheck then
						if plr.TeamColor == LineESPPlayer.TeamColor then
							lineColor = LineESPSettings.FriendlyColor
						else
							lineColor = LineESPSettings.EnemyColor
						end
					end
					line.Color = lineColor
					line.Transparency = LineESPSettings.Transparency
					
					repeat
						local dir = plr.Character.Head.CFrame:ToWorldSpace(offsetCFrame)
						offsetCFrame = offsetCFrame * CFrame.new(0, 0, LineESPSettings.Smoothness)
						local dirpos, vis = LineESPCamera:WorldToViewportPoint(Vector3.new(dir.X, dir.Y, dir.Z))
						if vis then
							check = true
							line.To = Vector2.new(dirpos.X, dirpos.Y)
							line.Visible = true
							offsetCFrame = CFrame.new(0, 0, -LineESPSettings.Length)
						end
					until check == true
				else 
					line.Visible = false
				end
			else 
				line.Visible = false
				if LineESPPlayers:FindFirstChild(plr.Name) == nil then
					line:Remove()
					PlayerLines[plr.Name] = nil
					connection:Disconnect()
				end
			end
		end)
		LineESPConnections[plr.Name] = connection
	end
	coroutine.wrap(Updater)()
end

local function InitializeLineESP()
	-- Add existing players
	for i, v in pairs(LineESPPlayers:GetPlayers()) do
		if v.Name ~= LineESPPlayer.Name then
			coroutine.wrap(LineESP)(v)
		end
	end

	-- Handle new players
	LineESPConnections.PlayerAdded = LineESPPlayers.PlayerAdded:Connect(function(newplr)
		if newplr.Name ~= LineESPPlayer.Name then
			coroutine.wrap(LineESP)(newplr)
		end
	end)
end

local function CleanupLineESP()
	-- Disconnect all connections
	for name, connection in pairs(LineESPConnections) do
		if connection then
			connection:Disconnect()
		end
	end
	LineESPConnections = {}
	
	-- Remove all lines
	for name, line in pairs(PlayerLines) do
		if line then
			line:Remove()
		end
	end
	PlayerLines = {}
end

-- 3D Line ESP UI Section --
local LineESPSection = ESPTab:DrawSection({
	Name = "3D Line ESP",
	Position = 'left'
});

LineESPSection:AddToggle({
	Name = "Enable 3D Lines",
	Flag = "LineESP_Enabled",
	Default = false,
	Callback = function(value)
		LineESPSettings.Enabled = value
		if value then
			InitializeLineESP()
			Notifier.new({
				Title = "3D Line ESP",
				Content = "3D Line ESP enabled!",
				Duration = 3,
				Icon = "rbxassetid://80056814972225"
			});
		else
			CleanupLineESP()
		end
	end,
});

LineESPSection:AddToggle({
	Name = "Team Check",
	Flag = "LineESP_TeamCheck",
	Default = false,
	Callback = function(value)
		LineESPSettings.TeamCheck = value
	end,
});

LineESPSection:AddToggle({
	Name = "Team Color",
	Flag = "LineESP_TeamColor",
	Default = false,
	Callback = function(value)
		LineESPSettings.TeamColor = value
	end,
});

LineESPSection:AddToggle({
	Name = "Auto Thickness",
	Flag = "LineESP_AutoThickness",
	Default = true,
	Callback = function(value)
		LineESPSettings.AutoThickness = value
	end,
});

-- 3D Line Appearance Section --
local LineESPAppearanceSection = ESPTab:DrawSection({
	Name = "3D Line Appearance",
	Position = 'right'
});

LineESPAppearanceSection:AddSlider({
	Name = "Line Length",
	Min = 5,
	Max = 50,
	Default = 15,
	Round = 0,
	Flag = "LineESP_Length",
	Callback = function(value)
		LineESPSettings.Length = value
	end
});

LineESPAppearanceSection:AddSlider({
	Name = "Line Thickness",
	Min = 1,
	Max = 10,
	Default = 1,
	Round = 0,
	Flag = "LineESP_Thickness",
	Callback = function(value)
		LineESPSettings.Thickness = value
	end
});

LineESPAppearanceSection:AddSlider({
	Name = "Transparency",
	Min = 0,
	Max = 1,
	Default = 1,
	Round = 2,
	Flag = "LineESP_Transparency",
	Callback = function(value)
		LineESPSettings.Transparency = value
	end
});

LineESPAppearanceSection:AddSlider({
	Name = "Smoothness",
	Min = 0.01,
	Max = 1,
	Default = 0.2,
	Round = 2,
	Flag = "LineESP_Smoothness",
	Callback = function(value)
		LineESPSettings.Smoothness = value
	end
});

-- 3D Line Colors Section --
local LineESPColorsSection = ESPTab:DrawSection({
	Name = "3D Line Colors",
	Position = 'right'
});

LineESPColorsSection:AddColorPicker({
	Name = "Line Color",
	Default = Color3.fromRGB(255, 203, 138),
	Flag = "LineESP_Color",
	Callback = function(value)
		LineESPSettings.Color = value
	end
});

LineESPColorsSection:AddColorPicker({
	Name = "Friendly Color",
	Default = Color3.fromRGB(0, 255, 0),
	Flag = "LineESP_FriendlyColor",
	Callback = function(value)
		LineESPSettings.FriendlyColor = value
	end
});

LineESPColorsSection:AddColorPicker({
	Name = "Enemy Color",
	Default = Color3.fromRGB(255, 0, 0),
	Flag = "LineESP_EnemyColor",
	Callback = function(value)
		LineESPSettings.EnemyColor = value
	end
});

LineESPColorsSection:AddParagraph({
	Title = "3D Line Info",
	Content = "3D Line ESP creates lines extending from players' heads in 3D space.\n\nFeatures:\n- 3D lines from player heads\n- Auto thickness based on distance\n- Team-based coloring\n- Adjustable length and smoothness\n- Perspective-based rendering\n\nLines appear as 3D extensions from players!"
});

-- Skeleton ESP Implementation --
local SkeletonESPSettings = {
	Enabled = false,
	Color = Color3.fromRGB(255, 0, 0),
	Thickness = 1,
	Transparency = 1,
	TeamCheck = false,
	TeamColor = false,
	FriendlyColor = Color3.fromRGB(0, 255, 0),
	EnemyColor = Color3.fromRGB(255, 0, 0)
}

-- Skeleton ESP Variables --
local SkeletonESPPlayers = game:GetService("Players")
local SkeletonESPPlayer = SkeletonESPPlayers.LocalPlayer
local SkeletonESPCamera = workspace.CurrentCamera
local SkeletonESPRS = game:GetService("RunService")
local SkeletonESPConnections = {}
local PlayerSkeletons = {}

-- Skeleton ESP Functions --
local function DrawSkeletonLine()
	local l = Drawing.new("Line")
	l.Visible = false
	l.From = Vector2.new(0, 0)
	l.To = Vector2.new(1, 1)
	l.Color = SkeletonESPSettings.Color
	l.Thickness = SkeletonESPSettings.Thickness
	l.Transparency = SkeletonESPSettings.Transparency
	return l
end

local function SkeletonESP(plr)
	repeat wait() until plr.Character ~= nil and plr.Character:FindFirstChild("Humanoid") ~= nil
	local limbs = {}
	local R15 = (plr.Character.Humanoid.RigType == Enum.HumanoidRigType.R15) and true or false
	
	if R15 then 
		limbs = {
			-- Spine
			Head_UpperTorso = DrawSkeletonLine(),
			UpperTorso_LowerTorso = DrawSkeletonLine(),
			-- Left Arm
			UpperTorso_LeftUpperArm = DrawSkeletonLine(),
			LeftUpperArm_LeftLowerArm = DrawSkeletonLine(),
			LeftLowerArm_LeftHand = DrawSkeletonLine(),
			-- Right Arm
			UpperTorso_RightUpperArm = DrawSkeletonLine(),
			RightUpperArm_RightLowerArm = DrawSkeletonLine(),
			RightLowerArm_RightHand = DrawSkeletonLine(),
			-- Left Leg
			LowerTorso_LeftUpperLeg = DrawSkeletonLine(),
			LeftUpperLeg_LeftLowerLeg = DrawSkeletonLine(),
			LeftLowerLeg_LeftFoot = DrawSkeletonLine(),
			-- Right Leg
			LowerTorso_RightUpperLeg = DrawSkeletonLine(),
			RightUpperLeg_RightLowerLeg = DrawSkeletonLine(),
			RightLowerLeg_RightFoot = DrawSkeletonLine(),
		}
	else 
		limbs = {
			Head_Spine = DrawSkeletonLine(),
			Spine = DrawSkeletonLine(),
			LeftArm = DrawSkeletonLine(),
			LeftArm_UpperTorso = DrawSkeletonLine(),
			RightArm = DrawSkeletonLine(),
			RightArm_UpperTorso = DrawSkeletonLine(),
			LeftLeg = DrawSkeletonLine(),
			LeftLeg_LowerTorso = DrawSkeletonLine(),
			RightLeg = DrawSkeletonLine(),
			RightLeg_LowerTorso = DrawSkeletonLine()
		}
	end
	
	PlayerSkeletons[plr.Name] = limbs
	
	local function Visibility(state)
		for i, v in pairs(limbs) do
			v.Visible = state
		end
	end

	local function Colorize(color)
		for i, v in pairs(limbs) do
			v.Color = color
		end
	end

	local function UpdaterR15()
		local connection
		connection = SkeletonESPRS.RenderStepped:Connect(function()
			if not SkeletonESPSettings.Enabled then
				Visibility(false)
				return
			end
			
			if plr.Character ~= nil and plr.Character:FindFirstChild("Humanoid") ~= nil and plr.Character:FindFirstChild("HumanoidRootPart") ~= nil and plr.Character.Humanoid.Health > 0 then
				-- Team check
				if SkeletonESPSettings.TeamCheck and plr.TeamColor == SkeletonESPPlayer.TeamColor then
					Visibility(false)
					return
				end
				
				local HUM, vis = SkeletonESPCamera:WorldToViewportPoint(plr.Character.HumanoidRootPart.Position)
				if vis then
					-- Head
					local H = SkeletonESPCamera:WorldToViewportPoint(plr.Character.Head.Position)
					if limbs.Head_UpperTorso.From ~= Vector2.new(H.X, H.Y) then
						--Spine
						local UT = SkeletonESPCamera:WorldToViewportPoint(plr.Character.UpperTorso.Position)
						local LT = SkeletonESPCamera:WorldToViewportPoint(plr.Character.LowerTorso.Position)
						-- Left Arm
						local LUA = SkeletonESPCamera:WorldToViewportPoint(plr.Character.LeftUpperArm.Position)
						local LLA = SkeletonESPCamera:WorldToViewportPoint(plr.Character.LeftLowerArm.Position)
						local LH = SkeletonESPCamera:WorldToViewportPoint(plr.Character.LeftHand.Position)
						-- Right Arm
						local RUA = SkeletonESPCamera:WorldToViewportPoint(plr.Character.RightUpperArm.Position)
						local RLA = SkeletonESPCamera:WorldToViewportPoint(plr.Character.RightLowerArm.Position)
						local RH = SkeletonESPCamera:WorldToViewportPoint(plr.Character.RightHand.Position)
						-- Left leg
						local LUL = SkeletonESPCamera:WorldToViewportPoint(plr.Character.LeftUpperLeg.Position)
						local LLL = SkeletonESPCamera:WorldToViewportPoint(plr.Character.LeftLowerLeg.Position)
						local LF = SkeletonESPCamera:WorldToViewportPoint(plr.Character.LeftFoot.Position)
						-- Right leg
						local RUL = SkeletonESPCamera:WorldToViewportPoint(plr.Character.RightUpperLeg.Position)
						local RLL = SkeletonESPCamera:WorldToViewportPoint(plr.Character.RightLowerLeg.Position)
						local RF = SkeletonESPCamera:WorldToViewportPoint(plr.Character.RightFoot.Position)

						--Head
						limbs.Head_UpperTorso.From = Vector2.new(H.X, H.Y)
						limbs.Head_UpperTorso.To = Vector2.new(UT.X, UT.Y)

						--Spine
						limbs.UpperTorso_LowerTorso.From = Vector2.new(UT.X, UT.Y)
						limbs.UpperTorso_LowerTorso.To = Vector2.new(LT.X, LT.Y)

						-- Left Arm
						limbs.UpperTorso_LeftUpperArm.From = Vector2.new(UT.X, UT.Y)
						limbs.UpperTorso_LeftUpperArm.To = Vector2.new(LUA.X, LUA.Y)

						limbs.LeftUpperArm_LeftLowerArm.From = Vector2.new(LUA.X, LUA.Y)
						limbs.LeftUpperArm_LeftLowerArm.To = Vector2.new(LLA.X, LLA.Y)

						limbs.LeftLowerArm_LeftHand.From = Vector2.new(LLA.X, LLA.Y)
						limbs.LeftLowerArm_LeftHand.To = Vector2.new(LH.X, LH.Y)

						-- Right Arm
						limbs.UpperTorso_RightUpperArm.From = Vector2.new(UT.X, UT.Y)
						limbs.UpperTorso_RightUpperArm.To = Vector2.new(RUA.X, RUA.Y)

						limbs.RightUpperArm_RightLowerArm.From = Vector2.new(RUA.X, RUA.Y)
						limbs.RightUpperArm_RightLowerArm.To = Vector2.new(RLA.X, RLA.Y)

						limbs.RightLowerArm_RightHand.From = Vector2.new(RLA.X, RLA.Y)
						limbs.RightLowerArm_RightHand.To = Vector2.new(RH.X, RH.Y)

						-- Left Leg
						limbs.LowerTorso_LeftUpperLeg.From = Vector2.new(LT.X, LT.Y)
						limbs.LowerTorso_LeftUpperLeg.To = Vector2.new(LUL.X, LUL.Y)

						limbs.LeftUpperLeg_LeftLowerLeg.From = Vector2.new(LUL.X, LUL.Y)
						limbs.LeftUpperLeg_LeftLowerLeg.To = Vector2.new(LLL.X, LLL.Y)

						limbs.LeftLowerLeg_LeftFoot.From = Vector2.new(LLL.X, LLL.Y)
						limbs.LeftLowerLeg_LeftFoot.To = Vector2.new(LF.X, LF.Y)

						-- Right Leg
						limbs.LowerTorso_RightUpperLeg.From = Vector2.new(LT.X, LT.Y)
						limbs.LowerTorso_RightUpperLeg.To = Vector2.new(RUL.X, RUL.Y)

						limbs.RightUpperLeg_RightLowerLeg.From = Vector2.new(RUL.X, RUL.Y)
						limbs.RightUpperLeg_RightLowerLeg.To = Vector2.new(RLL.X, RLL.Y)

						limbs.RightLowerLeg_RightFoot.From = Vector2.new(RLL.X, RLL.Y)
						limbs.RightLowerLeg_RightFoot.To = Vector2.new(RF.X, RF.Y)
					end

					-- Set skeleton color based on settings
					local skeletonColor = SkeletonESPSettings.Color
					if SkeletonESPSettings.TeamColor then
						skeletonColor = plr.TeamColor.Color
					elseif SkeletonESPSettings.TeamCheck then
						if plr.TeamColor == SkeletonESPPlayer.TeamColor then
							skeletonColor = SkeletonESPSettings.FriendlyColor
						else
							skeletonColor = SkeletonESPSettings.EnemyColor
						end
					end
					Colorize(skeletonColor)
					
					-- Update transparency and thickness
					for i, v in pairs(limbs) do
						v.Transparency = SkeletonESPSettings.Transparency
						v.Thickness = SkeletonESPSettings.Thickness
					end

					if limbs.Head_UpperTorso.Visible ~= true then
						Visibility(true)
					end
				else 
					if limbs.Head_UpperTorso.Visible ~= false then
						Visibility(false)
					end
				end
			else 
				if limbs.Head_UpperTorso.Visible ~= false then
					Visibility(false)
				end
				if SkeletonESPPlayers:FindFirstChild(plr.Name) == nil then 
					for i, v in pairs(limbs) do
						v:Remove()
					end
					PlayerSkeletons[plr.Name] = nil
					connection:Disconnect()
				end
			end
		end)
		SkeletonESPConnections[plr.Name] = connection
	end

	local function UpdaterR6()
		local connection
		connection = SkeletonESPRS.RenderStepped:Connect(function()
			if not SkeletonESPSettings.Enabled then
				Visibility(false)
				return
			end
			
			if plr.Character ~= nil and plr.Character:FindFirstChild("Humanoid") ~= nil and plr.Character:FindFirstChild("HumanoidRootPart") ~= nil and plr.Character.Humanoid.Health > 0 then
				-- Team check
				if SkeletonESPSettings.TeamCheck and plr.TeamColor == SkeletonESPPlayer.TeamColor then
					Visibility(false)
					return
				end
				
				local HUM, vis = SkeletonESPCamera:WorldToViewportPoint(plr.Character.HumanoidRootPart.Position)
				if vis then
					local H = SkeletonESPCamera:WorldToViewportPoint(plr.Character.Head.Position)
					if limbs.Head_Spine.From ~= Vector2.new(H.X, H.Y) then
						local T_Height = plr.Character.Torso.Size.Y/2 - 0.2
						local UT = SkeletonESPCamera:WorldToViewportPoint((plr.Character.Torso.CFrame * CFrame.new(0, T_Height, 0)).p)
						local LT = SkeletonESPCamera:WorldToViewportPoint((plr.Character.Torso.CFrame * CFrame.new(0, -T_Height, 0)).p)

						local LA_Height = plr.Character["Left Arm"].Size.Y/2 - 0.2
						local LUA = SkeletonESPCamera:WorldToViewportPoint((plr.Character["Left Arm"].CFrame * CFrame.new(0, LA_Height, 0)).p)
						local LLA = SkeletonESPCamera:WorldToViewportPoint((plr.Character["Left Arm"].CFrame * CFrame.new(0, -LA_Height, 0)).p)

						local RA_Height = plr.Character["Right Arm"].Size.Y/2 - 0.2
						local RUA = SkeletonESPCamera:WorldToViewportPoint((plr.Character["Right Arm"].CFrame * CFrame.new(0, RA_Height, 0)).p)
						local RLA = SkeletonESPCamera:WorldToViewportPoint((plr.Character["Right Arm"].CFrame * CFrame.new(0, -RA_Height, 0)).p)

						local LL_Height = plr.Character["Left Leg"].Size.Y/2 - 0.2
						local LUL = SkeletonESPCamera:WorldToViewportPoint((plr.Character["Left Leg"].CFrame * CFrame.new(0, LL_Height, 0)).p)
						local LLL = SkeletonESPCamera:WorldToViewportPoint((plr.Character["Left Leg"].CFrame * CFrame.new(0, -LL_Height, 0)).p)

						local RL_Height = plr.Character["Right Leg"].Size.Y/2 - 0.2
						local RUL = SkeletonESPCamera:WorldToViewportPoint((plr.Character["Right Leg"].CFrame * CFrame.new(0, RL_Height, 0)).p)
						local RLL = SkeletonESPCamera:WorldToViewportPoint((plr.Character["Right Leg"].CFrame * CFrame.new(0, -RL_Height, 0)).p)

						-- Head
						limbs.Head_Spine.From = Vector2.new(H.X, H.Y)
						limbs.Head_Spine.To = Vector2.new(UT.X, UT.Y)

						--Spine
						limbs.Spine.From = Vector2.new(UT.X, UT.Y)
						limbs.Spine.To = Vector2.new(LT.X, LT.Y)

						--Left Arm
						limbs.LeftArm.From = Vector2.new(LUA.X, LUA.Y)
						limbs.LeftArm.To = Vector2.new(LLA.X, LLA.Y)

						limbs.LeftArm_UpperTorso.From = Vector2.new(UT.X, UT.Y)
						limbs.LeftArm_UpperTorso.To = Vector2.new(LUA.X, LUA.Y)

						--Right Arm
						limbs.RightArm.From = Vector2.new(RUA.X, RUA.Y)
						limbs.RightArm.To = Vector2.new(RLA.X, RLA.Y)

						limbs.RightArm_UpperTorso.From = Vector2.new(UT.X, UT.Y)
						limbs.RightArm_UpperTorso.To = Vector2.new(RUA.X, RUA.Y)

						--Left Leg
						limbs.LeftLeg.From = Vector2.new(LUL.X, LUL.Y)
						limbs.LeftLeg.To = Vector2.new(LLL.X, LLL.Y)

						limbs.LeftLeg_LowerTorso.From = Vector2.new(LT.X, LT.Y)
						limbs.LeftLeg_LowerTorso.To = Vector2.new(LUL.X, LUL.Y)

						--Right Leg
						limbs.RightLeg.From = Vector2.new(RUL.X, RUL.Y)
						limbs.RightLeg.To = Vector2.new(RLL.X, RLL.Y)

						limbs.RightLeg_LowerTorso.From = Vector2.new(LT.X, LT.Y)
						limbs.RightLeg_LowerTorso.To = Vector2.new(RUL.X, RUL.Y)
					end

					-- Set skeleton color based on settings
					local skeletonColor = SkeletonESPSettings.Color
					if SkeletonESPSettings.TeamColor then
						skeletonColor = plr.TeamColor.Color
					elseif SkeletonESPSettings.TeamCheck then
						if plr.TeamColor == SkeletonESPPlayer.TeamColor then
							skeletonColor = SkeletonESPSettings.FriendlyColor
						else
							skeletonColor = SkeletonESPSettings.EnemyColor
						end
					end
					Colorize(skeletonColor)
					
					-- Update transparency and thickness
					for i, v in pairs(limbs) do
						v.Transparency = SkeletonESPSettings.Transparency
						v.Thickness = SkeletonESPSettings.Thickness
					end

					if limbs.Head_Spine.Visible ~= true then
						Visibility(true)
					end
				else 
					if limbs.Head_Spine.Visible ~= false then
						Visibility(false)
					end
				end
			else 
				if limbs.Head_Spine.Visible ~= false then
					Visibility(false)
				end
				if SkeletonESPPlayers:FindFirstChild(plr.Name) == nil then 
					for i, v in pairs(limbs) do
						v:Remove()
					end
					PlayerSkeletons[plr.Name] = nil
					connection:Disconnect()
				end
			end
		end)
		SkeletonESPConnections[plr.Name] = connection
	end

	if R15 then
		coroutine.wrap(UpdaterR15)()
	else 
		coroutine.wrap(UpdaterR6)()
	end
end

local function InitializeSkeletonESP()
	-- Add existing players
	for i, v in pairs(SkeletonESPPlayers:GetPlayers()) do
		if v.Name ~= SkeletonESPPlayer.Name then
			SkeletonESP(v)
		end
	end

	-- Handle new players
	SkeletonESPConnections.PlayerAdded = SkeletonESPPlayers.PlayerAdded:Connect(function(newplr)
		if newplr.Name ~= SkeletonESPPlayer.Name then
			SkeletonESP(newplr)
		end
	end)
end

local function CleanupSkeletonESP()
	-- Disconnect all connections
	for name, connection in pairs(SkeletonESPConnections) do
		if connection then
			connection:Disconnect()
		end
	end
	SkeletonESPConnections = {}
	
	-- Remove all skeletons
	for name, skeleton in pairs(PlayerSkeletons) do
		if skeleton then
			for i, v in pairs(skeleton) do
				v:Remove()
			end
		end
	end
	PlayerSkeletons = {}
end

-- Skeleton ESP UI Section --
local SkeletonESPSection = ESPTab:DrawSection({
	Name = "Skeleton ESP",
	Position = 'left'
});

SkeletonESPSection:AddToggle({
	Name = "Enable Skeleton",
	Flag = "SkeletonESP_Enabled",
	Default = false,
	Callback = function(value)
		SkeletonESPSettings.Enabled = value
		if value then
			InitializeSkeletonESP()
			Notifier.new({
				Title = "Skeleton ESP",
				Content = "Skeleton ESP enabled!",
				Duration = 3,
				Icon = "rbxassetid://80056814972225"
			});
		else
			CleanupSkeletonESP()
		end
	end,
});

SkeletonESPSection:AddToggle({
	Name = "Team Check",
	Flag = "SkeletonESP_TeamCheck",
	Default = false,
	Callback = function(value)
		SkeletonESPSettings.TeamCheck = value
	end,
});

SkeletonESPSection:AddToggle({
	Name = "Team Color",
	Flag = "SkeletonESP_TeamColor",
	Default = false,
	Callback = function(value)
		SkeletonESPSettings.TeamColor = value
	end,
});

SkeletonESPSection:AddSlider({
	Name = "Thickness",
	Min = 1,
	Max = 5,
	Default = 1,
	Round = 0,
	Flag = "SkeletonESP_Thickness",
	Callback = function(value)
		SkeletonESPSettings.Thickness = value
	end
});

SkeletonESPSection:AddSlider({
	Name = "Transparency",
	Min = 0,
	Max = 1,
	Default = 1,
	Round = 2,
	Flag = "SkeletonESP_Transparency",
	Callback = function(value)
		SkeletonESPSettings.Transparency = value
	end
});

-- Skeleton Colors Section --
local SkeletonColorsSection = ESPTab:DrawSection({
	Name = "Skeleton Colors",
	Position = 'right'
});

SkeletonColorsSection:AddColorPicker({
	Name = "Skeleton Color",
	Default = Color3.fromRGB(255, 0, 0),
	Flag = "SkeletonESP_Color",
	Callback = function(value)
		SkeletonESPSettings.Color = value
	end
});

SkeletonColorsSection:AddColorPicker({
	Name = "Friendly Color",
	Default = Color3.fromRGB(0, 255, 0),
	Flag = "SkeletonESP_FriendlyColor",
	Callback = function(value)
		SkeletonESPSettings.FriendlyColor = value
	end
});

SkeletonColorsSection:AddColorPicker({
	Name = "Enemy Color",
	Default = Color3.fromRGB(255, 0, 0),
	Flag = "SkeletonESP_EnemyColor",
	Callback = function(value)
		SkeletonESPSettings.EnemyColor = value
	end
});

SkeletonColorsSection:AddParagraph({
	Title = "Skeleton Info",
	Content = "Skeleton ESP shows player body structure with connected lines.\n\nFeatures:\n- Full body skeleton outline\n- Supports both R6 and R15 rigs\n- Team-based coloring\n- Adjustable thickness and transparency\n- Real-time limb tracking\n\nShows detailed player anatomy and movement!"
});

-- Distance ESP Implementation --
local DistanceESPSettings = {
	Enabled = false,
	TeamCheck = false,
	TeamColor = false,
	FontSize = 20,
	Color = Color3.fromRGB(255, 255, 255),
	FriendlyColor = Color3.fromRGB(0, 255, 0),
	EnemyColor = Color3.fromRGB(255, 0, 0)
}

local DistanceESPConnections = {}
local DistanceESPObjects = {}

local function CleanupDistanceESP()
	for _, connection in pairs(DistanceESPConnections) do
		if connection then
			connection:Disconnect()
		end
	end
	DistanceESPConnections = {}
	
	for _, objects in pairs(DistanceESPObjects) do
		if objects.text then
			objects.text.Visible = false
			objects.text:Remove()
		end
	end
	DistanceESPObjects = {}
end

local function CreateDistanceESP(player, character)
	if not character or not character.Parent then return end
	
	local humanoid = character:FindFirstChild("Humanoid")
	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	
	if not humanoid or not humanoidRootPart then return end
	
	local text = Drawing.new("Text")
	text.Visible = false
	text.Center = true
	text.Outline = true
	text.Font = 2
	text.Color = DistanceESPSettings.Color
	text.Size = DistanceESPSettings.FontSize
	
	local playerKey = tostring(player.UserId)
	DistanceESPObjects[playerKey] = {
		text = text,
		player = player,
		character = character,
		humanoidRootPart = humanoidRootPart
	}
	
	local function cleanup()
		if DistanceESPObjects[playerKey] then
			if DistanceESPObjects[playerKey].text then
				DistanceESPObjects[playerKey].text.Visible = false
				DistanceESPObjects[playerKey].text:Remove()
			end
			DistanceESPObjects[playerKey] = nil
		end
	end
	
	-- Clean up when character is removed
	local ancestryConnection = character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			cleanup()
		end
	end)
	
	-- Clean up when player dies
	local healthConnection = humanoid.HealthChanged:Connect(function(health)
		if health <= 0 or humanoid:GetState() == Enum.HumanoidStateType.Dead then
			cleanup()
		end
	end)
	
	DistanceESPConnections[playerKey .. "_ancestry"] = ancestryConnection
	DistanceESPConnections[playerKey .. "_health"] = healthConnection
end

local function UpdateDistanceESP()
	if not DistanceESPSettings.Enabled then return end
	
	local localPlayer = Players.LocalPlayer
	if not localPlayer or not localPlayer.Character or not localPlayer.Character:FindFirstChild("HumanoidRootPart") then
		return
	end
	
	local localPosition = localPlayer.Character.HumanoidRootPart.Position
	
	for playerKey, espData in pairs(DistanceESPObjects) do
		if espData.character and espData.character.Parent and espData.humanoidRootPart and espData.humanoidRootPart.Parent then
			-- Team check
			if DistanceESPSettings.TeamCheck then
				if espData.player.Team and localPlayer.Team and espData.player.Team == localPlayer.Team then
					espData.text.Visible = false
					continue
				end
			end
			
			-- Calculate distance
			local distance = (espData.humanoidRootPart.Position - localPosition).Magnitude
			local screenPos, onScreen = workspace.CurrentCamera:WorldToViewportPoint(espData.humanoidRootPart.Position)
			
			if onScreen then
				espData.text.Position = Vector2.new(screenPos.X, screenPos.Y)
				espData.text.Text = tostring(math.floor(distance))
				
				-- Set color based on team
				if DistanceESPSettings.TeamColor then
					if espData.player.Team and localPlayer.Team then
						if espData.player.Team == localPlayer.Team then
							espData.text.Color = DistanceESPSettings.FriendlyColor
						else
							espData.text.Color = DistanceESPSettings.EnemyColor
						end
					else
						espData.text.Color = DistanceESPSettings.EnemyColor
					end
				else
					espData.text.Color = DistanceESPSettings.Color
				end
				
				espData.text.Size = DistanceESPSettings.FontSize
				espData.text.Visible = true
			else
				espData.text.Visible = false
			end
		else
			-- Clean up invalid objects
			if espData.text then
				espData.text.Visible = false
				espData.text:Remove()
			end
			DistanceESPObjects[playerKey] = nil
		end
	end
end

local function InitializeDistanceESP()
	CleanupDistanceESP()
	
	-- Create ESP for existing players
	for _, player in pairs(Players:GetPlayers()) do
		if player ~= Players.LocalPlayer and player.Character then
			CreateDistanceESP(player, player.Character)
		end
	end
	
	-- Handle new characters
	local function onCharacterAdded(character, player)
		if player ~= Players.LocalPlayer then
			wait(0.1) -- Small delay to ensure character is fully loaded
			CreateDistanceESP(player, character)
		end
	end
	
	-- Connect to existing players
	for _, player in pairs(Players:GetPlayers()) do
		if player ~= Players.LocalPlayer then
			local charConnection = player.CharacterAdded:Connect(function(character)
				onCharacterAdded(character, player)
			end)
			DistanceESPConnections[tostring(player.UserId) .. "_char"] = charConnection
		end
	end
	
	-- Connect to new players
	local playerAddedConnection = Players.PlayerAdded:Connect(function(player)
		local charConnection = player.CharacterAdded:Connect(function(character)
			onCharacterAdded(character, player)
		end)
		DistanceESPConnections[tostring(player.UserId) .. "_char"] = charConnection
	end)
	DistanceESPConnections["playerAdded"] = playerAddedConnection
	
	-- Main update loop
	local renderConnection = RunService.RenderStepped:Connect(UpdateDistanceESP)
	DistanceESPConnections["render"] = renderConnection
end

-- Distance ESP UI Section --
local DistanceESPSection = ESPTab:DrawSection({
	Name = "Distance ESP",
	Position = 'right'
});

DistanceESPSection:AddToggle({
	Name = "Enable Distance ESP",
	Flag = "DistanceESP_Enabled",
	Default = false,
	Callback = function(value)
		DistanceESPSettings.Enabled = value
		if value then
			InitializeDistanceESP()
			Notifier.new({
				Title = "Distance ESP",
				Content = "Distance ESP enabled! Numbers show player distances.",
				Duration = 3,
				Icon = "rbxassetid://80056814972225"
			});
		else
			CleanupDistanceESP()
		end
	end,
});

DistanceESPSection:AddToggle({
	Name = "Team Check",
	Flag = "DistanceESP_TeamCheck",
	Default = false,
	Callback = function(value)
		DistanceESPSettings.TeamCheck = value
	end,
});

DistanceESPSection:AddToggle({
	Name = "Team Color",
	Flag = "DistanceESP_TeamColor",
	Default = false,
	Callback = function(value)
		DistanceESPSettings.TeamColor = value
	end,
});

DistanceESPSection:AddSlider({
	Name = "Font Size",
	Min = 10,
	Max = 30,
	Default = 20,
	Flag = "DistanceESP_FontSize",
	Callback = function(value)
		DistanceESPSettings.FontSize = value
	end,
});

-- Distance ESP Colors Section --
local DistanceColorsSection = ESPTab:DrawSection({
	Name = "Distance Colors",
	Position = 'right'
});

DistanceColorsSection:AddColorPicker({
	Name = "Default Color",
	Default = Color3.fromRGB(255, 255, 255),
	Flag = "DistanceESP_Color",
	Callback = function(value)
		DistanceESPSettings.Color = value
	end
});

DistanceColorsSection:AddColorPicker({
	Name = "Friendly Color",
	Default = Color3.fromRGB(0, 255, 0),
	Flag = "DistanceESP_FriendlyColor",
	Callback = function(value)
		DistanceESPSettings.FriendlyColor = value
	end
});

DistanceColorsSection:AddColorPicker({
	Name = "Enemy Color",
	Default = Color3.fromRGB(255, 0, 0),
	Flag = "DistanceESP_EnemyColor",
	Callback = function(value)
		DistanceESPSettings.EnemyColor = value
	end
});

DistanceColorsSection:AddParagraph({
	Title = "Distance Info",
	Content = "Distance ESP shows the exact distance to each player in studs.\n\nFeatures:\n- Real-time distance calculation\n- Clean numerical display\n- Team-based coloring\n- Adjustable font size\n- Automatic positioning\n\nPerfect for tactical awareness and positioning!"
});

-- Name ESP Implementation --
local NameESPPlayers = game:GetService("Players")
local NameESPRunService = game:GetService("RunService")

local NameESPSettings = {
	Enabled = false,
	TeamCheck = false,
	TeamColor = false,
	FontSize = 16,
	ShowDisplayName = true,
	ShowUsername = false,
	Color = Color3.fromRGB(255, 255, 255),
	FriendlyColor = Color3.fromRGB(0, 255, 0),
	EnemyColor = Color3.fromRGB(255, 0, 0)
}

local NameESPConnections = {}
local NameESPObjects = {}

local function CleanupNameESP()
	for _, connection in pairs(NameESPConnections) do
		if connection then
			connection:Disconnect()
		end
	end
	NameESPConnections = {}
	
	for _, objects in pairs(NameESPObjects) do
		if objects.text then
			objects.text.Visible = false
			objects.text:Remove()
		end
	end
	NameESPObjects = {}
end

local function CreateNameESP(player, character)
	if not character or not character.Parent then return end
	
	local humanoid = character:FindFirstChild("Humanoid")
	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	local head = character:FindFirstChild("Head")
	
	if not humanoid or not humanoidRootPart or not head then return end
	
	local text = Drawing.new("Text")
	text.Visible = false
	text.Center = true
	text.Outline = true
	text.Font = 2
	text.Color = NameESPSettings.Color
	text.Size = NameESPSettings.FontSize
	
	local playerKey = tostring(player.UserId)
	NameESPObjects[playerKey] = {
		text = text,
		player = player,
		character = character,
		head = head
	}
	
	local function cleanup()
		if NameESPObjects[playerKey] then
			if NameESPObjects[playerKey].text then
				NameESPObjects[playerKey].text.Visible = false
				NameESPObjects[playerKey].text:Remove()
			end
			NameESPObjects[playerKey] = nil
		end
	end
	
	-- Clean up when character is removed
	local ancestryConnection = character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			cleanup()
		end
	end)
	
	-- Clean up when player dies
	local healthConnection = humanoid.HealthChanged:Connect(function(health)
		if health <= 0 or humanoid:GetState() == Enum.HumanoidStateType.Dead then
			cleanup()
		end
	end)
	
	NameESPConnections[playerKey .. "_ancestry"] = ancestryConnection
	NameESPConnections[playerKey .. "_health"] = healthConnection
end

local function UpdateNameESP()
	if not NameESPSettings.Enabled then return end
	
	local localPlayer = NameESPPlayers.LocalPlayer
	if not localPlayer then return end
	
	for playerKey, espData in pairs(NameESPObjects) do
		if espData.character and espData.character.Parent and espData.head and espData.head.Parent then
			-- Team check
			if NameESPSettings.TeamCheck then
				if espData.player.Team and localPlayer.Team and espData.player.Team == localPlayer.Team then
					espData.text.Visible = false
					continue
				end
			end
			
			-- Calculate position above head
			local headPosition = espData.head.Position + Vector3.new(0, 2, 0)
			local screenPos, onScreen = workspace.CurrentCamera:WorldToViewportPoint(headPosition)
			
			if onScreen then
				espData.text.Position = Vector2.new(screenPos.X, screenPos.Y)
				
				-- Determine what name to show
				local displayText = ""
				if NameESPSettings.ShowDisplayName and espData.player.DisplayName and espData.player.DisplayName ~= "" then
					displayText = espData.player.DisplayName
				end
				
				if NameESPSettings.ShowUsername then
					if displayText ~= "" then
						displayText = displayText .. " (@" .. espData.player.Name .. ")"
					else
						displayText = espData.player.Name
					end
				end
				
				if displayText == "" then
					displayText = espData.player.Name
				end
				
				espData.text.Text = displayText
				
				-- Set color based on team
				if NameESPSettings.TeamColor then
					if espData.player.Team and localPlayer.Team then
						if espData.player.Team == localPlayer.Team then
							espData.text.Color = NameESPSettings.FriendlyColor
						else
							espData.text.Color = NameESPSettings.EnemyColor
						end
					else
						espData.text.Color = NameESPSettings.EnemyColor
					end
				else
					espData.text.Color = NameESPSettings.Color
				end
				
				espData.text.Size = NameESPSettings.FontSize
				espData.text.Visible = true
			else
				espData.text.Visible = false
			end
		else
			-- Clean up invalid objects
			if espData.text then
				espData.text.Visible = false
				espData.text:Remove()
			end
			NameESPObjects[playerKey] = nil
		end
	end
end

local function InitializeNameESP()
	CleanupNameESP()
	
	-- Create ESP for existing players
	for _, player in pairs(NameESPPlayers:GetPlayers()) do
		if player ~= NameESPPlayers.LocalPlayer and player.Character then
			CreateNameESP(player, player.Character)
		end
	end
	
	-- Handle new characters
	local function onCharacterAdded(character, player)
		if player ~= Players.LocalPlayer then
			wait(0.1) -- Small delay to ensure character is fully loaded
			CreateNameESP(player, character)
		end
	end
	
	-- Connect to existing players
	for _, player in pairs(NameESPPlayers:GetPlayers()) do
		if player ~= NameESPPlayers.LocalPlayer then
			local charConnection = player.CharacterAdded:Connect(function(character)
				onCharacterAdded(character, player)
			end)
			NameESPConnections[tostring(player.UserId) .. "_char"] = charConnection
		end
	end
	
	-- Connect to new players
	local playerAddedConnection = NameESPPlayers.PlayerAdded:Connect(function(player)
		local charConnection = player.CharacterAdded:Connect(function(character)
			onCharacterAdded(character, player)
		end)
		NameESPConnections[tostring(player.UserId) .. "_char"] = charConnection
	end)
	NameESPConnections["playerAdded"] = playerAddedConnection
	
	-- Main update loop
	local renderConnection = NameESPRunService.RenderStepped:Connect(UpdateNameESP)
	NameESPConnections["render"] = renderConnection
end

-- Name ESP UI Section --
local NameESPSection = ESPTab:DrawSection({
	Name = "Name ESP",
	Position = 'left'
});

NameESPSection:AddToggle({
	Name = "Enable Name ESP",
	Flag = "NameESP_Enabled",
	Default = false,
	Callback = function(value)
		NameESPSettings.Enabled = value
		if value then
			InitializeNameESP()
			Notifier.new({
				Title = "Name ESP",
				Content = "Name ESP enabled! Player names will appear above heads.",
				Duration = 3,
				Icon = "rbxassetid://80056814972225"
			});
		else
			CleanupNameESP()
		end
	end,
});

NameESPSection:AddToggle({
	Name = "Team Check",
	Flag = "NameESP_TeamCheck",
	Default = false,
	Callback = function(value)
		NameESPSettings.TeamCheck = value
	end,
});

NameESPSection:AddToggle({
	Name = "Team Color",
	Flag = "NameESP_TeamColor",
	Default = false,
	Callback = function(value)
		NameESPSettings.TeamColor = value
	end,
});

NameESPSection:AddToggle({
	Name = "Show Display Name",
	Flag = "NameESP_ShowDisplayName",
	Default = true,
	Callback = function(value)
		NameESPSettings.ShowDisplayName = value
	end,
});

NameESPSection:AddToggle({
	Name = "Show Username",
	Flag = "NameESP_ShowUsername",
	Default = false,
	Callback = function(value)
		NameESPSettings.ShowUsername = value
	end,
});

NameESPSection:AddSlider({
	Name = "Font Size",
	Min = 10,
	Max = 25,
	Default = 16,
	Flag = "NameESP_FontSize",
	Callback = function(value)
		NameESPSettings.FontSize = value
	end,
});

-- Name ESP Colors Section --
local NameColorsSection = ESPTab:DrawSection({
	Name = "Name Colors",
	Position = 'left'
});

NameColorsSection:AddColorPicker({
	Name = "Default Color",
	Default = Color3.fromRGB(255, 255, 255),
	Flag = "NameESP_Color",
	Callback = function(value)
		NameESPSettings.Color = value
	end
});

NameColorsSection:AddColorPicker({
	Name = "Friendly Color",
	Default = Color3.fromRGB(0, 255, 0),
	Flag = "NameESP_FriendlyColor",
	Callback = function(value)
		NameESPSettings.FriendlyColor = value
	end
});

NameColorsSection:AddColorPicker({
	Name = "Enemy Color",
	Default = Color3.fromRGB(255, 0, 0),
	Flag = "NameESP_EnemyColor",
	Callback = function(value)
		NameESPSettings.EnemyColor = value
	end
});

NameColorsSection:AddParagraph({
	Title = "Name Info",
	Content = "Name ESP displays player names above their heads for easy identification.\n\nFeatures:\n- Display names and usernames\n- Positioned above player heads\n- Team-based coloring\n- Customizable font size\n- Smart name formatting\n\nGreat for identifying players in crowded areas!"
});

--// Universal Aimbot Module by Exunys © CC0 1.0 Universal (2023 - 2024)

--// Cache
local game, workspace = game, workspace
local getrawmetatable, getmetatable, setmetatable, pcall, getgenv, next, tick = getrawmetatable, getmetatable, setmetatable, pcall, getgenv, next, tick
local Vector2new, Vector3zero, CFramenew, Color3fromRGB, Color3fromHSV, Drawingnew, TweenInfonew = Vector2.new, Vector3.zero, CFrame.new, Color3.fromRGB, Color3.fromHSV, Drawing.new, TweenInfo.new
local getupvalue, mousemoverel, tablefind, tableremove, stringlower, stringsub, mathclamp = debug.getupvalue, mousemoverel or (Input and Input.MouseMove), table.find, table.remove, string.lower, string.sub, math.clamp

local GameMetatable = getrawmetatable and getrawmetatable(game) or {
	__index = function(self, Index)
		return self[Index]
	end,
	__newindex = function(self, Index, Value)
		self[Index] = Value
	end
}

local __index = GameMetatable.__index
local __newindex = GameMetatable.__newindex
local getrenderproperty, setrenderproperty = getrenderproperty or __index, setrenderproperty or __newindex
local GetService = __index(game, "GetService")

--// Services
local RunService = GetService(game, "RunService")
local UserInputService = GetService(game, "UserInputService")
local TweenService = GetService(game, "TweenService")
local Players = GetService(game, "Players")

--// Service Methods
local LocalPlayer = __index(Players, "LocalPlayer")
local Camera = __index(workspace, "CurrentCamera")
local FindFirstChild, FindFirstChildOfClass = __index(game, "FindFirstChild"), __index(game, "FindFirstChildOfClass")
local GetDescendants = __index(game, "GetDescendants")
local WorldToViewportPoint = __index(Camera, "WorldToViewportPoint")
local GetPartsObscuringTarget = __index(Camera, "GetPartsObscuringTarget")
local GetMouseLocation = __index(UserInputService, "GetMouseLocation")
local GetPlayers = __index(Players, "GetPlayers")

--// Variables
local RequiredDistance, Typing, Running, ServiceConnections, Animation, OriginalSensitivity = 2000, false, false, {}
local Connect, Disconnect = __index(game, "DescendantAdded").Connect

--// Checking for multiple processes
if getgenv and getgenv().ExunysDeveloperAimbot and getgenv().ExunysDeveloperAimbot.Exit then
	getgenv().ExunysDeveloperAimbot:Exit()
end

--// Environment
getgenv().ExunysDeveloperAimbot = {
	DeveloperSettings = {
		UpdateMode = "RenderStepped",
		TeamCheckOption = "TeamColor",
		RainbowSpeed = 1
	},
	Settings = {
		Enabled = false,
		TeamCheck = false,
		AliveCheck = true,
		WallCheck = false,
		OffsetToMoveDirection = false,
		OffsetIncrement = 15,
		Sensitivity = 0,
		Sensitivity2 = 3.5,
		LockMode = 1,
		LockPart = "Head",
		TriggerKey = Enum.UserInputType.MouseButton2,
		Toggle = false
	},
	FOVSettings = {
		Enabled = true,
		Visible = true,
		Radius = 90,
		NumSides = 60,
		Thickness = 1,
		Transparency = 1,
		Filled = false,
		RainbowColor = false,
		RainbowOutlineColor = false,
		Color = Color3fromRGB(255, 255, 255),
		OutlineColor = Color3fromRGB(0, 0, 0),
		LockedColor = Color3fromRGB(255, 150, 150)
	},
	Blacklisted = {},
	FOVCircleOutline = Drawingnew("Circle"),
	FOVCircle = Drawingnew("Circle")
}

local Environment = getgenv().ExunysDeveloperAimbot

setrenderproperty(Environment.FOVCircle, "Visible", false)
setrenderproperty(Environment.FOVCircleOutline, "Visible", false)

--// Core Functions
local FixUsername = function(String)
	local Result
	for _, Value in next, GetPlayers(Players) do
		local Name = __index(Value, "Name")
		if stringsub(stringlower(Name), 1, #String) == stringlower(String) then
			Result = Name
		end
	end
	return Result
end

local GetRainbowColor = function()
	local RainbowSpeed = Environment.DeveloperSettings.RainbowSpeed
	return Color3fromHSV(tick() % RainbowSpeed / RainbowSpeed, 1, 1)
end

local ConvertVector = function(Vector)
	return Vector2new(Vector.X, Vector.Y)
end

local CancelLock = function()
	Environment.Locked = nil
	local FOVCircle = Environment.FOVCircle
	setrenderproperty(FOVCircle, "Color", Environment.FOVSettings.Color)
	__newindex(UserInputService, "MouseDeltaSensitivity", OriginalSensitivity)
	if Animation then
		Animation:Cancel()
	end
end

local GetClosestPlayer = function()
	local Settings = Environment.Settings
	local LockPart = Settings.LockPart

	if not Environment.Locked then
		RequiredDistance = Environment.FOVSettings.Enabled and Environment.FOVSettings.Radius or 2000

		for _, Value in next, GetPlayers(Players) do
			local Character = __index(Value, "Character")
			local Humanoid = Character and FindFirstChildOfClass(Character, "Humanoid")

			if Value ~= LocalPlayer and not tablefind(Environment.Blacklisted, __index(Value, "Name")) and Character and FindFirstChild(Character, LockPart) and Humanoid then
				local PartPosition, TeamCheckOption = __index(Character[LockPart], "Position"), Environment.DeveloperSettings.TeamCheckOption

				if Settings.TeamCheck and __index(Value, TeamCheckOption) == __index(LocalPlayer, TeamCheckOption) then
					continue
				end

				if Settings.AliveCheck and __index(Humanoid, "Health") <= 0 then
					continue
				end

				if Settings.WallCheck then
					local BlacklistTable = GetDescendants(__index(LocalPlayer, "Character"))
					for _, Value in next, GetDescendants(Character) do
						BlacklistTable[#BlacklistTable + 1] = Value
					end
					if #GetPartsObscuringTarget(Camera, {PartPosition}, BlacklistTable) > 0 then
						continue
					end
				end

				local Vector, OnScreen, Distance = WorldToViewportPoint(Camera, PartPosition)
				Vector = ConvertVector(Vector)
				Distance = (GetMouseLocation(UserInputService) - Vector).Magnitude

				if Distance < RequiredDistance and OnScreen then
					RequiredDistance, Environment.Locked = Distance, Value
				end
			end
		end
	elseif (GetMouseLocation(UserInputService) - ConvertVector(WorldToViewportPoint(Camera, __index(__index(__index(Environment.Locked, "Character"), LockPart), "Position")))).Magnitude > RequiredDistance then
		CancelLock()
	end
end

local Load = function()
	OriginalSensitivity = __index(UserInputService, "MouseDeltaSensitivity")
	local Settings, FOVCircle, FOVCircleOutline, FOVSettings, Offset = Environment.Settings, Environment.FOVCircle, Environment.FOVCircleOutline, Environment.FOVSettings

	ServiceConnections.RenderSteppedConnection = Connect(__index(RunService, Environment.DeveloperSettings.UpdateMode), function()
		local OffsetToMoveDirection, LockPart = Settings.OffsetToMoveDirection, Settings.LockPart

		if FOVSettings.Enabled and Settings.Enabled then
			for Index, Value in next, FOVSettings do
				if Index == "Color" then
					continue
				end
				if pcall(getrenderproperty, FOVCircle, Index) then
					setrenderproperty(FOVCircle, Index, Value)
					setrenderproperty(FOVCircleOutline, Index, Value)
				end
			end

			setrenderproperty(FOVCircle, "Color", (Environment.Locked and FOVSettings.LockedColor) or FOVSettings.RainbowColor and GetRainbowColor() or FOVSettings.Color)
			setrenderproperty(FOVCircleOutline, "Color", FOVSettings.RainbowOutlineColor and GetRainbowColor() or FOVSettings.OutlineColor)

			setrenderproperty(FOVCircleOutline, "Thickness", FOVSettings.Thickness + 1)
			setrenderproperty(FOVCircle, "Position", GetMouseLocation(UserInputService))
			setrenderproperty(FOVCircleOutline, "Position", GetMouseLocation(UserInputService))
		else
			setrenderproperty(FOVCircle, "Visible", false)
			setrenderproperty(FOVCircleOutline, "Visible", false)
		end

		if Running and Settings.Enabled then
			GetClosestPlayer()
			Offset = OffsetToMoveDirection and __index(FindFirstChildOfClass(__index(Environment.Locked, "Character"), "Humanoid"), "MoveDirection") * (mathclamp(Settings.OffsetIncrement, 1, 30) / 10) or Vector3zero

			if Environment.Locked then
				local LockedPosition_Vector3 = __index(__index(Environment.Locked, "Character")[LockPart], "Position")
				local LockedPosition = WorldToViewportPoint(Camera, LockedPosition_Vector3 + Offset)

				if Environment.Settings.LockMode == 2 then
					-- Higher sensitivity = more snappy movement
					local sensitivity_multiplier = Settings.Sensitivity2 > 0 and Settings.Sensitivity2 or 1
					mousemoverel((LockedPosition.X - GetMouseLocation(UserInputService).X) * sensitivity_multiplier, (LockedPosition.Y - GetMouseLocation(UserInputService).Y) * sensitivity_multiplier)
				else
					if Settings.Sensitivity > 0 then
						-- Higher sensitivity = faster tween (more snappy)
						local tween_speed = 1 / (Settings.Sensitivity + 0.1) -- Invert sensitivity for tween speed
						Animation = TweenService:Create(Camera, TweenInfonew(tween_speed, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {CFrame = CFramenew(Camera.CFrame.Position, LockedPosition_Vector3)})
						Animation:Play()
					else
						__newindex(Camera, "CFrame", CFramenew(Camera.CFrame.Position, LockedPosition_Vector3 + Offset))
					end
					__newindex(UserInputService, "MouseDeltaSensitivity", 0)
				end
				setrenderproperty(FOVCircle, "Color", FOVSettings.LockedColor)
			end
		end
	end)

	ServiceConnections.InputBeganConnection = Connect(__index(UserInputService, "InputBegan"), function(Input)
		local TriggerKey, Toggle = Settings.TriggerKey, Settings.Toggle
		if Typing then
			return
		end
		if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode == TriggerKey or Input.UserInputType == TriggerKey then
			if Toggle then
				Running = not Running
				if not Running then
					CancelLock()
				end
			else
				Running = true
			end
		end
	end)

	ServiceConnections.InputEndedConnection = Connect(__index(UserInputService, "InputEnded"), function(Input)
		local TriggerKey, Toggle = Settings.TriggerKey, Settings.Toggle
		if Toggle or Typing then
			return
		end
		if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode == TriggerKey or Input.UserInputType == TriggerKey then
			Running = false
			CancelLock()
		end
	end)
end

ServiceConnections.TypingStartedConnection = Connect(__index(UserInputService, "TextBoxFocused"), function()
	Typing = true
end)

ServiceConnections.TypingEndedConnection = Connect(__index(UserInputService, "TextBoxFocusReleased"), function()
	Typing = false
end)

function Environment.Exit(self)
	assert(self, "EXUNYS_AIMBOT-V3.Exit: Missing parameter #1 \"self\" <table>.")
	for Index, _ in next, ServiceConnections do
		Disconnect(ServiceConnections[Index])
	end
	Load = nil; ConvertVector = nil; CancelLock = nil; GetClosestPlayer = nil; GetRainbowColor = nil; FixUsername = nil
	self.FOVCircle:Remove()
	self.FOVCircleOutline:Remove()
	getgenv().ExunysDeveloperAimbot = nil
end

function Environment.Restart()
	for Index, _ in next, ServiceConnections do
		Disconnect(ServiceConnections[Index])
	end
	Load()
end

function Environment.Blacklist(self, Username)
	assert(self, "EXUNYS_AIMBOT-V3.Blacklist: Missing parameter #1 \"self\" <table>.")
	assert(Username, "EXUNYS_AIMBOT-V3.Blacklist: Missing parameter #2 \"Username\" <string>.")
	Username = FixUsername(Username)
	assert(self, "EXUNYS_AIMBOT-V3.Blacklist: User "..Username.." couldn't be found.")
	self.Blacklisted[#self.Blacklisted + 1] = Username
end

function Environment.Whitelist(self, Username)
	assert(self, "EXUNYS_AIMBOT-V3.Whitelist: Missing parameter #1 \"self\" <table>.")
	assert(Username, "EXUNYS_AIMBOT-V3.Whitelist: Missing parameter #2 \"Username\" <string>.")
	Username = FixUsername(Username)
	assert(Username, "EXUNYS_AIMBOT-V3.Whitelist: User "..Username.." couldn't be found.")
	local Index = tablefind(self.Blacklisted, Username)
	assert(Index, "EXUNYS_AIMBOT-V3.Whitelist: User "..Username.." is not blacklisted.")
	tableremove(self.Blacklisted, Index)
end

function Environment.GetClosestPlayer()
	GetClosestPlayer()
	local Value = Environment.Locked
	CancelLock()
	return Value
end

Environment.Load = Load
setmetatable(Environment, {__call = Load})

-- Creating Main Section --
local AimbotSection = MainTab:DrawSection({
	Name = "Aimbot Settings",
	Position = 'left'
});

AimbotSection:AddToggle({
	Name = "Enable Aimbot",
	Flag = "Aimbot_Enabled",
	Default = false,
	Callback = function(value)
		Environment.Settings.Enabled = value
		if value then
			Environment.Load()
			Notifier.new({
				Title = "Aimbot",
				Content = "Aimbot enabled!",
				Duration = 3,
				Icon = "rbxassetid://80056814972225"
			});
		else
			if Environment.Exit then
				Environment:Exit()
			end
		end
	end,
});

AimbotSection:AddToggle({
	Name = "Team Check",
	Flag = "Aimbot_TeamCheck",
	Default = false,
	Callback = function(value)
		Environment.Settings.TeamCheck = value
	end,
});

AimbotSection:AddToggle({
	Name = "Wall Check",
	Flag = "Aimbot_WallCheck",
	Default = false,
	Callback = function(value)
		Environment.Settings.WallCheck = value
	end,
});

AimbotSection:AddToggle({
	Name = "Show FOV Circle",
	Flag = "Aimbot_FOVVisible",
	Default = true,
	Callback = function(value)
		Environment.FOVSettings.Visible = value
	end,
});

AimbotSection:AddSlider({
	Name = "FOV Radius",
	Min = 10,
	Max = 500,
	Default = 90,
	Round = 0,
	Flag = "Aimbot_FOVRadius",
	Callback = function(value)
		Environment.FOVSettings.Radius = value
	end
});

AimbotSection:AddSlider({
	Name = "Sensitivity (Higher = More Snappy)",
	Min = 0,
	Max = 10,
	Default = 0,
	Round = 1,
	Flag = "Aimbot_Sensitivity",
	Callback = function(value)
		Environment.Settings.Sensitivity = value
	end
});

AimbotSection:AddDropdown({
	Name = "Lock Part",
	Default = "Head",
	Flag = "Aimbot_LockPart",
	Values = {"Head", "Torso", "HumanoidRootPart"},
	Callback = function(value)
		Environment.Settings.LockPart = value
	end
});

AimbotSection:AddDropdown({
	Name = "Lock Mode",
	Default = "Camera",
	Flag = "Aimbot_LockMode",
	Values = {"Camera", "Mouse"},
	Callback = function(value)
		Environment.Settings.LockMode = value == "Camera" and 1 or 2
	end
});

AimbotSection:AddColorPicker({
	Name = "FOV Color",
	Default = Color3.fromRGB(255, 255, 255),
	Flag = "Aimbot_FOVColor",
	Callback = function(value)
		Environment.FOVSettings.Color = value
	end
});

AimbotSection:AddParagraph({
	Title = "Controls",
	Content = "Hold Right Mouse Button to aim\nAll aimbot settings are saved to config!"
});

-- Creating Misc Category --
Window:DrawCategory({
	Name = "Misc"
});

local SettingTab = Window:DrawTab({
	Icon = "settings-3",
	Name = "Settings",
	Type = "Single",
	EnableScrolling = true
});

local ThemeTab = Window:DrawTab({
	Icon = "paintbrush",
	Name = "Themes",
	Type = "Single"
});

-- UI Settings Section
do
	local Settings = SettingTab:DrawSection({
		Name = "UI Settings",
	});

Settings:AddToggle({
	Name = "Alway Show Frame",
	Default = false,
	Callback = function(v)
		Window.AlwayShowTab = v;
	end,
});

Settings:AddColorPicker({
	Name = "Highlight",
	Default = Color3.fromRGB(128, 0, 128), -- Purple color
	Callback = function(v)
		Compkiller.Colors.Highlight = v;
		Compkiller:RefreshCurrentColor();
	end,
});

Settings:AddColorPicker({
	Name = "Toggle Color",
	Default = Compkiller.Colors.Toggle,
	Callback = function(v)
		Compkiller.Colors.Toggle = v;
		
		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddColorPicker({
	Name = "Drop Color",
	Default = Compkiller.Colors.DropColor,
	Callback = function(v)
		Compkiller.Colors.DropColor = v;

		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddColorPicker({
	Name = "Risky",
	Default = Compkiller.Colors.Risky,
	Callback = function(v)
		Compkiller.Colors.Risky = v;

		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddColorPicker({
	Name = "Mouse Enter",
	Default = Compkiller.Colors.MouseEnter,
	Callback = function(v)
		Compkiller.Colors.MouseEnter = v;

		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddColorPicker({
	Name = "Block Color",
	Default = Compkiller.Colors.BlockColor,
	Callback = function(v)
		Compkiller.Colors.BlockColor = v;

		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddColorPicker({
	Name = "Background Color",
	Default = Compkiller.Colors.BGDBColor,
	Callback = function(v)
		Compkiller.Colors.BGDBColor = v;

		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddColorPicker({
	Name = "Block Background Color",
	Default = Compkiller.Colors.BlockBackground,
	Callback = function(v)
		Compkiller.Colors.BlockBackground = v;

		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddColorPicker({
	Name = "Stroke Color",
	Default = Compkiller.Colors.StrokeColor,
	Callback = function(v)
		Compkiller.Colors.StrokeColor = v;

		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddColorPicker({
	Name = "High Stroke Color",
	Default = Compkiller.Colors.HighStrokeColor,
	Callback = function(v)
		Compkiller.Colors.HighStrokeColor = v;

		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddColorPicker({
	Name = "Switch Color",
	Default = Compkiller.Colors.SwitchColor,
	Callback = function(v)
		Compkiller.Colors.SwitchColor = v;

		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddColorPicker({
	Name = "Line Color",
	Default = Compkiller.Colors.LineColor,
	Callback = function(v)
		Compkiller.Colors.LineColor = v;

		Compkiller:RefreshCurrentColor(v);
	end,
});

Settings:AddButton({
	Name = "Get Theme",
	Callback = function()
		print(Compkiller:GetTheme())
		
		Notifier.new({
			Title = "Notification",
			Content = "Copied Them Color to your clipboard",
			Duration = 5,
			Icon = "rbxassetid://80056814972225"
		});
	end,
});

Settings:AddButton({
	Name = "Unload GUI",
	Callback = function()
		-- Show confirmation notification
		Notifier.new({
			Title = "GUI Unloading",
			Content = "Unloading ARC.GG in 3 seconds...",
			Duration = 3,
			Icon = "rbxassetid://80056814972225"
		});
		
		-- Use spawn to avoid stack overflow
		task.spawn(function()
			-- Wait 3 seconds then unload
			task.wait(3)
			
			-- Clean up Silent Aim safely
			pcall(function()
				if SilentAimConnection then
					SilentAimConnection:Disconnect()
					SilentAimConnection = nil
				end
				if silent_aim_mouse_box then
					silent_aim_mouse_box.Visible = false
					silent_aim_mouse_box:Remove()
				end
				if silent_aim_fov_circle then
					silent_aim_fov_circle.Visible = false
					silent_aim_fov_circle:Remove()
				end
			end)
			
			-- Clean up Aimbot safely
			pcall(function()
				if Environment and Environment.Exit then
					Environment:Exit()
				end
			end)
			
			-- Clean up Bot Module safely
			pcall(function()
				if BotModule and BotModule.Cleanup then
					BotModule.Cleanup()
				end
			end)
			
			-- Clear global variables safely
			pcall(function()
				if getgenv then
					getgenv().ExunysDeveloperAimbot = nil
				end
			end)
			
			-- Destroy Window object if it exists
			pcall(function()
				if Window and Window.Parent then
					Window.Parent:Destroy()
				end
			end)
			
			-- Clean up Compkiller Windows table
			pcall(function()
				if Compkiller and Compkiller.Windows then
					for i, window in pairs(Compkiller.Windows) do
						if window and window.Parent then
							window:Destroy()
						end
					end
					Compkiller.Windows = {}
				end
			end)
			
			-- Find and destroy the main ScreenGui
			pcall(function()
				local CoreGui = game:GetService("CoreGui")
				for _, gui in pairs(CoreGui:GetChildren()) do
					if gui:IsA("ScreenGui") and (string.find(gui.Name, "compkiller_") or string.find(gui.Name, "u?name=compkiller_")) then
						gui:Destroy()
						break -- Exit loop once found and destroyed
					end
				end
			end)
			
			print("ARC.GG GUI has been unloaded successfully!")
		end)
	end,
});

ThemeTab:DrawSection({
	Name = "UI Themes"
}):AddDropdown({
	Name = "Select Theme",
	Default = "Purple Rose", -- Changed to Purple Rose
	Values = {
		"Default",
		"Dark Green",
		"Dark Blue",
		"Purple Rose",
		"Skeet"
	},
	Callback = function(v)
		Compkiller:SetTheme(v)
	end,
})
end -- End of Settings section

-- Creating Config Tab --
do
	local ConfigUI = Window:DrawConfig({
		Name = "Config",
		Icon = "folder",
		Config = ConfigManager
	});

	ConfigUI:Init();
end

