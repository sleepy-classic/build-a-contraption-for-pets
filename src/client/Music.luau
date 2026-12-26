--!strict

local Lighting = game:GetService('Lighting')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local SoundService = game:GetService('SoundService')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local AudioCfg: any = require(Config:WaitForChild('Audio'))
local Remotes: any = ReplicatedStorage:WaitForChild('Remotes')

local Client = require(script.Parent.Client)

local Music = {}

local MOODS = {
	{ key = 'musicDay', name = 'Calm Day', audioKey = 'musicDay' },
	{ key = 'musicNight', name = 'Night', audioKey = 'musicNight' },
	{ key = 'musicRain', name = 'Rain', audioKey = 'musicRain' },
	{ key = 'musicStorm', name = 'Storm', audioKey = 'musicStorm' },
	{ key = 'musicEvent', name = 'Event', audioKey = 'musicEvent' },
}

local sound: Sound? = nil
local currentMood = ''
local currentTrackId = 0

local function isNight(): boolean
	local clock = Lighting.ClockTime
	return clock >= 18.5 or clock < 5.5
end

local function pickMood(): string
	if Client.event and Client.event.active == true then
		return 'musicEvent'
	end
	if isNight() then
		return 'musicNight'
	end
	local weather = Client.weather
	local id = if weather and type(weather.id) == 'string' then weather.id else 'clear'
	if id == 'storm' or id == 'meteor' then
		return 'musicStorm'
	end
	if id == 'rain' or id == 'fog' then
		return 'musicRain'
	end
	return 'musicDay'
end

local function moodName(key: string): string
	for _, def in MOODS do
		if def.key == key then
			return def.name
		end
	end
	return 'Calm Day'
end

local function stopSound()
	if sound then
		sound:Stop()
		sound:Destroy()
		sound = nil
	end
	currentTrackId = 0
	currentMood = ''
end

local function ensureSound(key: string, volume: number)
	local id = tonumber(AudioCfg[key]) or 0
	if id <= 0 then
		if sound then
			sound:Stop()
			sound:Destroy()
			sound = nil
		end
		currentTrackId = 0
		currentMood = key
		return
	end
	if sound and currentTrackId == id then
		sound.Volume = volume
		if not sound.IsPlaying then
			sound:Play()
		end
		currentMood = key
		return
	end
	if sound then
		sound:Destroy()
		sound = nil
	end
	local created = Instance.new('Sound')
	created.Name = 'MoodMusic_' .. key
	created.SoundId = 'rbxassetid://' .. tostring(id)
	created.Looped = true
	created.Volume = volume
	created.Parent = SoundService
	created:Play()
	sound = created
	currentTrackId = id
	currentMood = key
end

local function tick()
	local state = Client.state
	local settings = state and state.settings
	local enabled = settings == nil or settings.music ~= false
	local volume = Client.musicVolume() * 0.45
	if not enabled or volume <= 0.001 then
		stopSound()
		return
	end
	local mood = pickMood()
	if mood ~= currentMood then
		ensureSound(mood, volume)
	elseif sound then
		sound.Volume = volume
	else
		ensureSound(mood, volume)
	end
end

function Music.current(): string
	return moodName(currentMood)
end

function Music.toggle()
	local state = Client.state
	if not state then
		return
	end
	local enabled = not (state.settings.music == true)
	state.settings.music = enabled
	Remotes.SettingsRequest:FireServer('music', enabled)
	tick()
end

function Music.start()
	task.spawn(function()
		while true do
			tick()
			task.wait(0.6)
		end
	end)
end

return Music
