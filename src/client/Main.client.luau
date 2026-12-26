--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')
local RunService = game:GetService('RunService')
local ProximityPromptService = game:GetService('ProximityPromptService')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Format = require(Shared:WaitForChild('Format'))
local Formula = require(Shared:WaitForChild('Formula'))
local Rarities = require(Shared:WaitForChild('Config'):WaitForChild('Rarities'))

local Client = require(script.Parent.Client)
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local LaunchFx = require(script.Parent.LaunchFx)
local WorldFx = require(script.Parent.WorldFx)
local Ambient = require(script.Parent.Ambient)
local Music = require(script.Parent.Music)
local Ui = require(script.Parent.Ui)
local Tutorial = require(script.Parent.Tutorial)
local Photo = require(script.Parent.Photo)

local remotes: any = ReplicatedStorage:WaitForChild('Remotes')
local lastTextScale = -1

Hud.build()
Panels.build()
Tutorial.build()
Photo.build()
WorldFx.start()
Ambient.start()
Music.start()

Client.openPanel = function(name: string)
	Panels.open(name)
end
Client.closePanel = Panels.close
Client.replay = LaunchFx.playReplay
Client.togglePhoto = Photo.toggle

Client.requestLaunch = function()
	if not Client.state then
		return
	end
	if os.clock() >= Client.cooldownEnd then
		remotes.LaunchRequest:FireServer()
	else
		Client.queued = true
	end
end

remotes.StateSync.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	Client.state = payload.state
	Client.env = payload.env or {}
	Client.now = payload.now or os.time()
	if payload.weather ~= nil then
		Client.weather = payload.weather
	end
	Client.push()
end)

remotes.LaunchResult.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' or not payload.ok then
		return
	end
	if type(payload.cooldown) == 'number' then
		Client.cooldownEnd = os.clock() + payload.cooldown
		Client.cooldownTotal = payload.cooldown
	end
	if type(payload.rolls) == 'table' then
		for _, roll in payload.rolls do
			local def = roll and roll.rarity and Rarities.defs[roll.rarity]
			if def and def.index >= 5 then
				Client.bestHatch = {
					petId = roll.petId,
					petName = roll.petName,
					rarity = roll.rarity,
					mutation = roll.mutation,
					trait = roll.trait,
					evo = 0,
				}
			end
		end
	end
	LaunchFx.playOwn(payload)
end)

remotes.HatchResult.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	LaunchFx.onHatchResult(payload)
end)

remotes.TradeSync.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	Panels.setTrade(payload)
end)

remotes.MarketSync.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	Panels.setMarket(payload)
end)

remotes.GuildSync.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	Panels.setGuild(payload)
end)

remotes.LaunchBroadcast.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	if payload.userId ~= Client.player.UserId then
		LaunchFx.playRemote(payload.userId, payload)
	end
end)

remotes.OverclockResult.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' or not payload.ok then
		return
	end
	Hud.toast('Overclocked! +' .. Format.num(payload.gears) .. ' Gears', 'good')
	Client.playSound('overclockRelease', 0.8)
end)

remotes.EventSync.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	Client.event = payload
	Hud.refresh()
	if payload.active and payload.name then
		Hud.toast(payload.name .. ': ' .. (payload.desc or ''), 'good')
	end
end)

remotes.LeaderboardSync.OnClientEvent:Connect(function(payload: any)
	Client.leaderboard = payload
	Panels.refresh()
end)

remotes.Announce.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	Hud.announce(payload.text or '', payload.rarity)
end)

remotes.Toast.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	Hud.toast(payload.text or '', payload.kind)
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt.Name == 'VisitPrompt' then
		Panels.show('visit')
	end
end)

RunService.RenderStepped:Connect(function(dt: number)
	Hud.update(dt)
	Tutorial.animate(dt)
	local scale = Client.textScale()
	if scale ~= lastTextScale then
		lastTextScale = scale
		Ui.applyTextScale(scale)
	end
end)

RunService.Heartbeat:Connect(function()
	if Client.state and Formula.hasAutoLaunch(Client.state) then
		if os.clock() >= Client.cooldownEnd and not Client.queued then
			Client.cooldownEnd = os.clock() + 0.9
			remotes.LaunchRequest:FireServer()
		end
	end
end)
