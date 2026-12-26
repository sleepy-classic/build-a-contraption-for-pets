--!strict

local Players = game:GetService('Players')
local MarketplaceService = game:GetService('MarketplaceService')
local RunService = game:GetService('RunService')

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)
local Remotes = require(script.Parent.Remotes)
local Launch = require(script.Parent.Launch)
local Contraption = require(script.Parent.Contraption)
local Shop = require(script.Parent.Shop)
local Live = require(script.Parent.Live)
local Social = require(script.Parent.Social)
local PetOps = require(script.Parent.PetOps)
local Trade = require(script.Parent.Trade)
local Market = require(script.Parent.Market)
local Meta = require(script.Parent.Meta)
local Guild = require(script.Parent.Guild)
local Wild = require(script.Parent.Wild)
local Treasure = require(script.Parent.Treasure)
local Weather = require(script.Parent.Weather)
local Bonus = require(script.Parent.Bonus)

local Shared = game:GetService('ReplicatedStorage'):WaitForChild('Shared')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local Extras = require(Shared:WaitForChild('Config'):WaitForChild('Extras'))

math.randomseed(os.time())

local remotes = Remotes.init()
Game.remotes = remotes

World.setup()
World.setLuckyCatHandler(function(player: Player)
	Bonus.handle(player, 'lucky_cat', nil)
end)
World.setLandmarkHandler(function(player: Player, id: string)
	Bonus.handle(player, 'landmark', id)
end)
Live.startLoop()
Weather.start()
Social.startLoop()
Game.start()
Launch.start()
Trade.start()
Market.start()
Wild.start()
Treasure.start()

local slotByUser: { [number]: number } = {}

local function claimSlot(userId: number): number
	local used: { [number]: boolean } = {}
	for _, slot in slotByUser do
		used[slot] = true
	end
	for i = 1, 30 do
		if not used[i] then
			slotByUser[userId] = i
			return i
		end
	end
	slotByUser[userId] = 1
	return 1
end

local function applyOffline(player: Player, state: any)
	local now = os.time()
	local last = tonumber(state.flags.lastSeen) or now
	local elapsed = math.max(0, now - last)
	local cap = Formula.offlineCapSeconds(state)
	local cps = Formula.cps(state, Game.env(player))
	local offer = 0
	if elapsed >= Extras.offline.minSeconds then
		offer = math.floor(cps * math.min(elapsed, cap) * Extras.offline.rate)
	end
	state.flags.offlineOffer = offer
	state.flags.offlineDigest = {
		elapsed = elapsed,
		offer = offer,
		capped = elapsed > cap,
		feeder = Formula.buildingLevel(state, 'feeder') > 0,
		affinity = math.floor(elapsed / 3600 * Extras.affinity.pointsPerHour),
	}
	state.flags.lastSeen = now
	if offer > 0 then
		Game.toast(player, 'Welcome back! Collect ' .. Format.num(offer) .. ' offline coins in Rewards', 'good')
	end
end

local function onPlayerAdded(player: Player)
	local state = Data.load(player)
	local slot = claimSlot(player.UserId)
	World.createBase(slot, player.UserId)
	Game.ensureQuests(state, player.UserId)
	Game.ensureContracts(state, player.UserId)
	Game.applyAffinity(state)
	Market.collectMailbox(player)
	applyOffline(player, state)
	World.updateBase(player.UserId, state)
	Guild.sendState(player)
	Bonus.onJoin(player, state)

	player.CharacterAdded:Connect(function()
		task.wait(0.15)
		if player.Character then
			World.teleport(player, player.UserId)
		end
		PetOps.applyCompanionAttr(player, Data.get(player))
	end)
	if player.Character then
		PetOps.applyCompanionAttr(player, state)
		task.defer(function()
			World.teleport(player, player.UserId)
		end)
	end

	task.spawn(function()
		Shop.refreshPasses(player)
		Game.refreshSocial(player)
		Game.sync(player)
	end)
end

local function safe(fn: (...any) -> (), label: string): (...any) -> ()
	return function(...)
		local args = table.pack(...)
		local ok, err = pcall(function()
			fn(table.unpack(args, 1, args.n))
		end)
		if not ok then
			warn('[Server] ' .. label .. ' failed: ' .. tostring(err))
		end
	end
end

remotes.LaunchRequest.OnServerEvent:Connect(safe(function(player: Player)
	Launch.handle(player)
end, 'LaunchRequest'))

remotes.HatchChoice.OnServerEvent:Connect(safe(function(player: Player, pendingId: any, index: any, choice: any)
	Launch.handleChoice(player, pendingId, index, choice)
end, 'HatchChoice'))

remotes.PetAction.OnServerEvent:Connect(safe(function(player: Player, action: any, a: any, b: any)
	PetOps.handle(player, action, a, b)
end, 'PetAction'))

remotes.TradeAction.OnServerEvent:Connect(safe(function(player: Player, action: any, a: any, b: any, c: any)
	Trade.handle(player, action, a, b, c)
end, 'TradeAction'))

remotes.MarketAction.OnServerEvent:Connect(safe(function(player: Player, action: any, a: any, b: any)
	Market.handle(player, action, a, b)
end, 'MarketAction'))

remotes.MetaAction.OnServerEvent:Connect(safe(function(player: Player, action: any, a: any, b: any)
	Meta.handle(player, action, a, b)
end, 'MetaAction'))

remotes.UpgradeRequest.OnServerEvent:Connect(safe(function(player: Player, stat: any)
	Contraption.handleUpgrade(player, stat)
end, 'UpgradeRequest'))

remotes.PartRequest.OnServerEvent:Connect(safe(function(player: Player, payload: any)
	Contraption.handlePart(player, payload)
end, 'PartRequest'))

remotes.OverclockRequest.OnServerEvent:Connect(safe(function(player: Player)
	Contraption.handleOverclock(player)
end, 'OverclockRequest'))

remotes.ClaimRequest.OnServerEvent:Connect(safe(function(player: Player, claimId: any)
	if type(claimId) ~= 'string' then
		return
	end
	if string.sub(claimId, 1, 5) == 'code:' then
		Shop.redeemCode(player, string.sub(claimId, 6))
		return
	end
	Live.handleClaim(player, claimId)
end, 'ClaimRequest'))

remotes.SettingsRequest.OnServerEvent:Connect(safe(function(player: Player, key: any, value: any)
	if type(key) ~= 'string' then
		return
	end
	local state = Data.get(player)
	if not state or not state.settings then
		return
	end
	if state.settings[key] == nil then
		return
	end
	if key == 'uiScale' then
		if type(value) ~= 'number' then
			return
		end
		state.settings[key] = math.clamp(value, 0.8, 1.3)
	elseif key == 'textScale' then
		if type(value) ~= 'number' then
			return
		end
		state.settings[key] = math.clamp(value, 0.8, 1.3)
	elseif key == 'musicVolume' then
		if type(value) ~= 'number' then
			return
		end
		state.settings[key] = math.clamp(value, 0, 1)
	else
		if type(value) ~= 'boolean' then
			return
		end
		state.settings[key] = value
	end
	Game.sync(player)
end, 'SettingsRequest'))

remotes.VisitRequest.OnServerEvent:Connect(safe(function(player: Player, targetUserId: any)
	Social.handleVisit(player, targetUserId)
end, 'VisitRequest'))

remotes.LikeRequest.OnServerEvent:Connect(safe(function(player: Player, targetUserId: any)
	Social.handleLike(player, targetUserId)
end, 'LikeRequest'))

MarketplaceService.ProcessReceipt = function(receipt)
	return Shop.processReceipt(receipt)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, _passId: number, purchased: boolean)
	if purchased then
		task.spawn(function()
			Shop.refreshPasses(player)
			Game.toast(player, 'Pass activated!', 'good')
		end)
	end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player: Player)
	local state = Data.get(player)
	if state then
		state.flags.lastSeen = os.time()
	end
	Launch.resolvePending(player, 'place')
	Trade.onPlayerLeave(player)
	slotByUser[player.UserId] = nil
	World.removeBase(player.UserId)
	Data.release(player)
end)

game:BindToClose(function()
	if RunService:IsStudio() then
		return
	end
	for _, player in Players:GetPlayers() do
		Launch.resolvePending(player, 'place')
	end
	Data.saveAll()
	task.wait(1)
end)
