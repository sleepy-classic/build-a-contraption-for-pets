--!strict

local Lighting = game:GetService('Lighting')
local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)

local Weather = {}

local function defById(id: string): any?
	for _, def in ExtrasAny.weather.types do
		if def.id == id then
			return def
		end
	end
	return nil
end

function Weather.apply(def: any?)
	local cc = Lighting:FindFirstChild('SkyTint')
	local id = if def then def.id else 'clear'
	if cc and cc:IsA('ColorCorrectionEffect') then
		cc.Brightness = 0
		cc.Contrast = 0.08
	end
	if id == 'rain' then
		Lighting.ClockTime = 15.2
		Lighting.Brightness = 1.9
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(214, 226, 246)
			cc.Saturation = 0.08
		end
	elseif id == 'rainbow' then
		Lighting.ClockTime = 14.2
		Lighting.Brightness = 2.2
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(255, 244, 255)
			cc.Saturation = 0.24
		end
	elseif id == 'stars' then
		Lighting.ClockTime = 21.5
		Lighting.Brightness = 1.5
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(214, 222, 255)
			cc.Saturation = 0.2
		end
	elseif id == 'storm' then
		Lighting.ClockTime = 19.2
		Lighting.Brightness = 1.4
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(200, 214, 255)
			cc.Saturation = 0.12
		end
	elseif id == 'night' then
		Lighting.ClockTime = 0.4
		Lighting.Brightness = 1.6
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(210, 224, 255)
			cc.Saturation = 0.18
		end
	elseif id == 'fog' then
		Lighting.ClockTime = 10.4
		Lighting.Brightness = 1.8
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(240, 246, 255)
			cc.Saturation = 0.08
		end
	elseif id == 'meteor' then
		Lighting.ClockTime = 20.4
		Lighting.Brightness = 1.5
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(235, 220, 255)
			cc.Saturation = 0.2
		end
	elseif id == 'aurora' then
		Lighting.ClockTime = 22.5
		Lighting.Brightness = 1.6
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(200, 255, 235)
			cc.Saturation = 0.22
		end
	else
		Lighting.ClockTime = 14.0
		Lighting.Brightness = 2.1
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(255, 252, 246)
			cc.Saturation = 0.22
		end
	end
end

function Weather.set(id: string, silent: boolean?)
	local def = defById(id) or defById('clear')
	if not def then
		return
	end
	Game.weather = def
	if not Game.eventState then
		Weather.apply(def)
	end
	if not silent then
		for _, player in Players:GetPlayers() do
			if Data.get(player) then
				Game.toast(player, 'Weather: ' .. def.name, 'info')
				Game.sync(player)
			end
		end
	end
end

function Weather.start()
	local types = ExtrasAny.weather.types
	local index = math.random(1, #types)
	Weather.set(types[index].id, true)
	task.spawn(function()
		while true do
			task.wait(ExtrasAny.weather.interval)
			index = (index % #types) + 1
			Weather.set(types[index].id, false)
		end
	end)
end

return Weather
