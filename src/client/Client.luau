--!strict

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local SoundService = game:GetService('SoundService')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local WorldCfg = require(Config:WaitForChild('World'))
local AudioCfg: any = require(Config:WaitForChild('Audio'))

local Client = {
	player = Players.LocalPlayer,
	state = nil :: any,
	env = {} :: any,
	event = nil :: any,
	weather = nil :: any,
	bestHatch = nil :: any,
	leaderboard = nil :: any,
	cooldownEnd = 0,
	cooldownTotal = 6,
	lastLaunch = 0,
	queued = false,
	now = os.time(),
	listeners = {} :: { () -> () },
	requestLaunch = nil :: (() -> ())?,
	openPanel = nil :: ((string) -> ())?,
	closePanel = nil :: (() -> ())?,
	replay = nil :: ((any) -> ())?,
	togglePhoto = nil :: (() -> ())?,
}

function Client.onUpdate(fn: () -> ())
	table.insert(Client.listeners, fn)
end

function Client.push()
	for _, fn in Client.listeners do
		local ok, err = pcall(fn)
		if not ok then
			warn('[Client] listener failed: ' .. tostring(err))
		end
	end
end

function Client.findBase(userId: number): Folder?
	local bases = workspace:FindFirstChild('Bases')
	if not bases then
		return nil
	end
	return bases:FindFirstChild('Base_' .. tostring(userId)) :: Folder?
end

function Client.originOf(base: Instance?): Vector3
	if not base then
		return Vector3.new(0, WorldCfg.baseHeight, 0)
	end
	local originPart = base:FindFirstChild('Origin')
	if originPart and originPart:IsA('BasePart') then
		return originPart.Position
	end
	return Vector3.new(0, WorldCfg.baseHeight, 0)
end

function Client.luck(): number
	if not Client.state then
		return 1
	end
	return Formula.luck(Client.state, Client.env)
end

function Client.cooldownDuration(): number
	if not Client.state then
		return 6
	end
	return Formula.cooldown(Client.state.launcher, Client.state)
end

function Client.reducedMotion(): boolean
	local settings = Client.state and Client.state.settings
	return settings ~= nil and settings.reduceMotion == true
end

function Client.uiScale(): number
	local settings = Client.state and Client.state.settings
	local value = if settings and type(settings.uiScale) == 'number' then settings.uiScale else 1
	return math.clamp(value, 0.8, 1.3)
end

function Client.colorblind(): boolean
	local settings = Client.state and Client.state.settings
	return settings ~= nil and settings.colorblind == true
end

function Client.musicVolume(): number
	local settings = Client.state and Client.state.settings
	local value = if settings and type(settings.musicVolume) == 'number' then settings.musicVolume else 0.6
	return math.clamp(value, 0, 1)
end

function Client.textScale(): number
	local settings = Client.state and Client.state.settings
	local value = if settings and type(settings.textScale) == 'number' then settings.textScale else 1
	return math.clamp(value, 0.8, 1.3)
end

function Client.holdConfirm(): boolean
	local settings = Client.state and Client.state.settings
	return settings ~= nil and settings.holdConfirm == true
end

function Client.playSound(key: string, volume: number?, pitch: number?)
	if not Client.state then
		return
	end
	local settings = Client.state.settings
	if settings and settings.sound == false then
		return
	end
	local id = AudioCfg[key]
	if not id or id <= 0 then
		return
	end
	local sound = Instance.new('Sound')
	sound.SoundId = 'rbxassetid://' .. tostring(id)
	sound.Volume = volume or 0.6
	if pitch then
		sound.PlaybackSpeed = pitch
	end
	sound.Parent = SoundService
	sound:Play()
	task.delay(4, function()
		sound:Destroy()
	end)
end

return Client
