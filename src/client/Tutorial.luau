--!strict

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Theme = require(Config:WaitForChild('Theme'))

local Client = require(script.Parent.Client)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)

local Remotes: any = ReplicatedStorage:WaitForChild('Remotes')

local Tutorial = {}

local gui: ScreenGui
local caption: Frame
local captionLabel: TextLabel
local arrow: Frame
local arrowScale: UIScale
local skipButton: TextButton
local step = 0
local stepStart = 0
local running = false
local arrowTime = 0

local steps: { any } = {
	{ text = 'Tap LAUNCH to roll your first pet!', anchor = 'launch', check = function(state: any)
		return state.stats.launches >= 1
	end },
	{ text = 'Pets hop into your pen and earn coins for you.', anchor = nil, check = function(_state: any, elapsed: number)
		return elapsed > 3.4
	end },
	{ text = 'Open Build and place a Fan on an empty pad.', anchor = 'build', check = function(state: any)
		return state.stats.partsPlaced >= 1
	end },
	{ text = 'Claim your daily reward from the gift box.', anchor = 'gift', check = function(state: any)
		return state.flags.lastDaily ~= nil and state.flags.lastDaily ~= ''
	end },
	{ text = 'Your rarest pets stand on the pedestals. Have fun!', anchor = nil, check = function(_state: any, elapsed: number)
		return elapsed > 3.8
	end },
}

local function hideAll()
	if caption then
		caption.Visible = false
	end
	if arrow then
		arrow.Visible = false
	end
	if skipButton then
		skipButton.Visible = false
	end
end

local function showStep(index: number)
	step = index
	stepStart = os.clock()
	local def = steps[index]
	if not def then
		Tutorial.finish()
		return
	end
	caption.Visible = true
	captionLabel.Text = def.text
	skipButton.Visible = index >= 2
	arrow.Visible = def.anchor ~= nil
	if not def.anchor then
		arrow.Visible = false
	end
	Client.playSound('uiOpen', 0.35)
end

function Tutorial.build()
	local playerGui = Players.LocalPlayer:WaitForChild('PlayerGui')
	gui = Instance.new('ScreenGui')
	gui.Name = 'ContraptionTutorial'
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 6
	gui.Parent = playerGui

	caption = Ui.new('Frame', {
		Name = 'Caption',
		Size = UDim2.fromOffset(320, 52),
		Position = UDim2.new(0.5, 0, 1, -166),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 8,
		Parent = gui,
	})
	Ui.corner(caption, 18)
	Ui.stroke(caption, Theme.gold, 0.45, 1.5)
	captionLabel = Ui.label(caption, {
		text = '',
		size = UDim2.new(1, -24, 1, 0),
		position = UDim2.fromOffset(12, 0),
		textSize = Theme.text.small,
		font = Theme.fontBold,
		color = Theme.white,
		alignX = Enum.TextXAlignment.Center,
		wrapped = true,
		z = 9,
	})

	local arrowHolder = Ui.new('Frame', {
		Name = 'Arrow',
		Size = UDim2.fromOffset(74, 74),
		Position = UDim2.fromOffset(0, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 9,
		Parent = gui,
	})
	arrow = arrowHolder
	local ring = Ui.new('Frame', {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.gold,
		BackgroundTransparency = 0.72,
		BorderSizePixel = 0,
		Parent = arrow,
	})
	Ui.corner(ring, 999)
	Ui.stroke(ring, Theme.white, 0.25, 2)
	arrowScale = Instance.new('UIScale')
	arrowScale.Parent = arrow

	skipButton = Ui.button(gui, {
		name = 'Skip',
		text = 'Skip',
		size = UDim2.fromOffset(68, 32),
		position = UDim2.new(1, -12, 1, -166),
		anchor = Vector2.new(1, 1),
		color = Theme.glass,
		transparency = 0.2,
		corner = 16,
		textSize = Theme.text.small,
		z = 9,
		onClick = function()
			Tutorial.finish()
		end,
	})
	skipButton.Visible = false

	Client.onUpdate(Tutorial.update)
end

function Tutorial.update()
	if not gui then
		return
	end
	local state = Client.state
	if not state then
		return
	end
	if state.flags.tutorialDone then
		if running then
			running = false
			hideAll()
		end
		return
	end
	if not running then
		running = true
		showStep(1)
		return
	end
	local def = steps[step]
	if not def then
		Tutorial.finish()
		return
	end
	local elapsed = os.clock() - stepStart
	if def.check(state, elapsed) then
		if step >= #steps then
			Tutorial.finish()
		else
			showStep(step + 1)
		end
	end
end

function Tutorial.animate(dt: number)
	if not gui or not caption then
		return
	end
	if not running or Panels.isOpen() then
		if caption.Visible then
			hideAll()
		end
		return
	end
	local def = steps[step]
	local visible = def ~= nil
	caption.Visible = visible
	skipButton.Visible = visible and step >= 2
	if not visible or not def then
		arrow.Visible = false
		return
	end
	if def.anchor then
		local pos = Hud.anchor(def.anchor)
		if pos then
			arrow.Visible = true
			arrow.Position = UDim2.fromOffset(pos.X, pos.Y)
			arrowTime += dt
			arrowScale.Scale = 1 + 0.1 * math.sin(arrowTime * 6)
		else
			arrow.Visible = false
		end
	else
		arrow.Visible = false
	end
end

function Tutorial.finish()
	if not running and step == 0 then
		return
	end
	running = false
	step = 0
	hideAll()
	Remotes.ClaimRequest:FireServer('tutorial')
	Client.playSound('uiOpen', 0.5)
end

return Tutorial
