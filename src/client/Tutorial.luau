--!strict

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Theme = require(Config:WaitForChild('Theme'))

local Client = require(script.Parent.Client)
local Ui = require(script.Parent.Ui)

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

local launchPos = UDim2.new(0.5, 0, 1, -86)
local buildPos = UDim2.new(0, 31, 0.36, 75)
local giftPos = UDim2.new(0, 28, 0, 26)

local steps: { any } = {
	{ text = 'Tap LAUNCH to roll your first pet!', arrowPos = launchPos, check = function(state: any)
		return state.stats.launches >= 1
	end },
	{ text = 'Pets run to the pen and make coins for you.', arrowPos = nil, check = function(_state: any, elapsed: number)
		return elapsed > 3.5
	end },
	{ text = 'Open Build on the left and place a Fan on an empty pad.', arrowPos = buildPos, check = function(state: any)
		return state.stats.partsPlaced >= 1
	end },
	{ text = 'Claim your daily reward in the gift box.', arrowPos = giftPos, check = function(state: any)
		return state.flags.lastDaily ~= nil and state.flags.lastDaily ~= ''
	end },
	{ text = 'Your rarest pets stand on the pedestals. Great job!', arrowPos = nil, check = function(_state: any, elapsed: number)
		return elapsed > 4
	end },
}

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
	if def.arrowPos then
		arrow.Visible = true
		arrow.Position = def.arrowPos
	else
		arrow.Visible = false
	end
	Client.playSound('uiOpen', 0.35)
end

function Tutorial.build()
	local playerGui = Players.LocalPlayer:WaitForChild('PlayerGui')
	gui = Instance.new('ScreenGui')
	gui.Name = 'ContraptionTutorial'
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = playerGui

	caption = Ui.new('Frame', {
		Name = 'Caption',
		Size = UDim2.fromOffset(280, 46),
		Position = UDim2.new(0.5, 0, 1, -186),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.22,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 8,
		Parent = gui,
	})
	Ui.corner(caption, 23)
	Ui.stroke(caption, Theme.white, 0.5, 1)
	captionLabel = Ui.label(caption, {
		text = '',
		size = UDim2.new(1, -24, 1, 0),
		position = UDim2.fromOffset(12, 0),
		textSize = 13,
		font = Theme.fontBold,
		color = Theme.white,
		alignX = Enum.TextXAlignment.Center,
		wrapped = true,
		z = 9,
	})

	arrow = Ui.new('Frame', {
		Name = 'Arrow',
		Size = UDim2.fromOffset(66, 66),
		Position = launchPos,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.gold,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 9,
		Parent = gui,
	})
	Ui.corner(arrow, 999)
	Ui.stroke(arrow, Theme.white, 0.2, 2)
	arrowScale = Instance.new('UIScale')
	arrowScale.Parent = arrow

	skipButton = Ui.button(gui, {
		name = 'Skip',
		text = 'Skip',
		size = UDim2.fromOffset(64, 30),
		position = UDim2.new(1, -10, 1, -186),
		anchor = Vector2.new(1, 1),
		color = Theme.softInk,
		textSize = 12,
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
			caption.Visible = false
			arrow.Visible = false
			skipButton.Visible = false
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
	if not running or not arrow.Visible then
		return
	end
	arrowTime += dt
	arrowScale.Scale = 1 + 0.12 * math.sin(arrowTime * 6)
	arrow.Rotation = math.sin(arrowTime * 3) * 8
end

function Tutorial.finish()
	if not running and step == 0 then
		return
	end
	running = false
	step = 0
	if caption then
		caption.Visible = false
	end
	if arrow then
		arrow.Visible = false
	end
	if skipButton then
		skipButton.Visible = false
	end
	Remotes.ClaimRequest:FireServer('tutorial')
	Client.playSound('uiOpen', 0.5)
end

return Tutorial
