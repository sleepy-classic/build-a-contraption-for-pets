--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)
local Live = require(script.Parent.Live)

local Bonus = {}

local function today(): string
	return os.date('!%Y-%m-%d', os.time())
end

local function clampAffinity(state: any)
	local cap = ExtrasAny.affinity.maxLevel * ExtrasAny.affinity.pointsPerLevel
	for _, entry in state.pets do
		entry.affinity = math.min(cap, entry.affinity or 0)
	end
end

local function upgradeBase(player: Player, state: any)
	local level = Formula.baseLevel(state)
	local cost = Formula.baseUpgradeCost(state)
	if not cost then
		Game.toast(player, 'Base is already at max level', 'info')
		return
	end
	if state.coins < cost then
		Game.toast(player, 'Need ' .. Format.num(cost) .. ' coins for the next base upgrade', 'warn')
		return
	end
	state.coins -= cost
	state.baseLevel = level + 1
	state.stats.baseUpgrades = (state.stats.baseUpgrades or 0) + 1
	Game.bumpQuest(state, 'upgrades', 1)
	Game.toast(player, 'Base upgraded to Lv ' .. tostring(level + 1) .. ' - ' .. Formula.baseTitle(state), 'good')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function claimDailyChest(player: Player, state: any)
	local def = ExtrasAny.bonus.dailyChest
	if state.flags.dailyChest == today() then
		Game.toast(player, 'Daily chest already opened today', 'info')
		return
	end
	state.flags.dailyChest = today()
	local low = math.floor(tonumber(def.coinsMin) or 900)
	local high = math.floor(tonumber(def.coinsMax) or 3500)
	local coins = math.random(low, math.max(low, high))
	state.coins += coins
	local msg = '+' .. Format.num(coins) .. ' coins'
	if math.random() < (tonumber(def.gearsChance) or 0) then
		state.gears = (state.gears or 0) + 1
		msg ..= ' and 1 Gear'
	end
	if math.random() < (tonumber(def.luckyChance) or 0) then
		state.luckyBalls = math.min(Formula.luckyCap(state), (state.luckyBalls or 0) + 1)
		msg ..= ' and a Lucky Ball'
	end
	state.stats.chests = (state.stats.chests or 0) + 1
	Game.toast(player, 'Daily chest: ' .. msg, 'gold')
	Game.sync(player)
end

local function visitCafe(player: Player, state: any)
	local def = ExtrasAny.bonus.cafe
	if state.flags.lastCafe == today() then
		Game.toast(player, 'The Pet Café already served you today', 'info')
		return
	end
	state.flags.lastCafe = today()
	local growth = math.max(1, math.floor(tonumber(def.growth) or 1))
	local affinity = math.max(0, math.floor(tonumber(def.affinity) or 2))
	local fed = 0
	for _, entry in state.pets do
		if (entry.grow or 0) < Extras.grow.max then
			entry.grow = math.min(Extras.grow.max, (entry.grow or 0) + growth)
			fed += 1
		end
		entry.affinity = (entry.affinity or 0) + affinity
	end
	clampAffinity(state)
	state.stats.cafes = (state.stats.cafes or 0) + 1
	state.stats.feeds = (state.stats.feeds or 0) + fed
	Game.toast(player, 'Pet Café: ' .. tostring(fed) .. ' pets got a free treat', 'good')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function visitToybox(player: Player, state: any)
	local def = ExtrasAny.bonus.toybox
	if state.flags.lastToybox == today() then
		Game.toast(player, 'The Toybox is empty until tomorrow', 'info')
		return
	end
	state.flags.lastToybox = today()
	local points = math.max(1, math.floor(tonumber(def.affinity) or 6))
	for _, entry in state.pets do
		entry.affinity = (entry.affinity or 0) + points
	end
	clampAffinity(state)
	state.stats.toyboxes = (state.stats.toyboxes or 0) + 1
	Game.toast(player, 'Toybox time! Every pet gained +' .. tostring(points) .. ' affinity', 'good')
	Game.sync(player)
end

local function openSupply(player: Player, state: any)
	local def = ExtrasAny.bonus.supply
	local now = os.time()
	local cooldown = math.max(1, tonumber(def.cooldown) or 600)
	local waitLeft = math.floor(cooldown - (now - (tonumber(state.flags.lastSupply) or 0)))
	if waitLeft > 0 then
		Game.toast(player, 'Supply drop arrives in ' .. tostring(waitLeft) .. 's', 'info')
		return
	end
	state.flags.lastSupply = now
	local low = math.floor(tonumber(def.coinsMin) or 1500)
	local high = math.floor(tonumber(def.coinsMax) or 6000)
	local coins = math.random(low, math.max(low, high))
	state.coins += coins
	local msg = '+' .. Format.num(coins) .. ' coins'
	if math.random() < (tonumber(def.gearsChance) or 0) then
		state.gears = (state.gears or 0) + 1
		msg ..= ' + 1 Gear'
	end
	if math.random() < (tonumber(def.luckyChance) or 0) then
		state.luckyBalls = math.min(Formula.luckyCap(state), (state.luckyBalls or 0) + 1)
		msg ..= ' + 1 Lucky Ball'
	end
	state.stats.supplies = (state.stats.supplies or 0) + 1
	Game.toast(player, 'Supply drop: ' .. msg, 'gold')
	Game.sync(player)
end

local function startParade(player: Player, state: any)
	local def = ExtrasAny.bonus.parade
	local now = os.time()
	local cooldown = math.max(1, tonumber(def.cooldown) or 300)
	local waitLeft = math.floor(cooldown - (now - (tonumber(state.flags.lastParade) or 0)))
	if waitLeft > 0 then
		Game.toast(player, 'Pet Parade restarts in ' .. tostring(waitLeft) .. 's', 'info')
		return
	end
	local duration = math.max(5, math.floor(tonumber(def.duration) or 30))
	state.flags.lastParade = now
	state.flags.paradeUntil = now + duration
	state.stats.parades = (state.stats.parades or 0) + 1
	Game.toast(player, 'Pet Parade! Bonus luck and coins for ' .. tostring(duration) .. 's', 'good')
	Game.sync(player)
end

local function callMeteor(player: Player, state: any)
	local def = ExtrasAny.bonus.meteor
	local now = os.time()
	local cooldown = math.max(1, tonumber(def.cooldown) or 600)
	local waitLeft = math.floor(cooldown - (now - (tonumber(state.flags.lastMeteor) or 0)))
	if waitLeft > 0 then
		Game.toast(player, 'Next meteor shower in ' .. tostring(waitLeft) .. 's', 'info')
		return
	end
	local duration = math.max(5, math.floor(tonumber(def.duration) or 25))
	state.flags.lastMeteor = now
	state.flags.meteorUntil = now + duration
	state.boosts.luckUntil = math.max(tonumber(state.boosts.luckUntil) or 0, now) + math.floor(tonumber(def.luckBoost) or 90)
	state.stats.meteors = (state.stats.meteors or 0) + 1
	Game.toast(player, 'Meteor Shower! Luck and mutation chance are boosted', 'gold')
	Game.sync(player)
end

local function petLuckyCat(player: Player, state: any)
	local def = ExtrasAny.bonus.luckyCat
	local now = os.time()
	local cooldown = math.max(1, tonumber(def.cooldown) or 600)
	local waitLeft = math.floor(cooldown - (now - (tonumber(state.flags.lastLuckyCat) or 0)))
	if waitLeft > 0 then
		Game.toast(player, 'The Lucky Cat needs a nap for ' .. tostring(waitLeft) .. 's', 'info')
		return
	end
	state.flags.lastLuckyCat = now
	state.boosts.luckUntil = math.max(tonumber(state.boosts.luckUntil) or 0, now) + math.floor(tonumber(def.luckBoost) or 180)
	state.stats.luckyCats = (state.stats.luckyCats or 0) + 1
	Game.toast(player, 'The Lucky Cat purrs: x2 Luck for 3 minutes!', 'gold')
	Game.sync(player)
end

local function discoverLandmark(player: Player, state: any, id: any)
	if type(id) ~= 'string' or id == '' then
		return
	end
	state.flags.landmarks = state.flags.landmarks or {}
	if state.flags.landmarks[id] then
		Game.toast(player, 'Landmark already discovered', 'info')
		return
	end
	state.flags.landmarks[id] = true
	local coins = 1500
	local gears = 0
	local lucky = 0
	if id == 'base_mountain' then
		coins = 5000
	elseif id == 'base_treehouse' then
		coins = 5000
		gears = 1
	elseif id == 'base_garden' then
		coins = 4000
		lucky = 1
	elseif string.sub(id, 1, 5) == 'isle_' then
		coins = 2000
		gears = 1
	end
	state.coins += coins
	if gears > 0 then
		state.gears = (state.gears or 0) + gears
	end
	if lucky > 0 then
		state.luckyBalls = math.min(Formula.luckyCap(state), (state.luckyBalls or 0) + lucky)
	end
	local msg = '+' .. Format.num(coins) .. ' coins'
	if gears > 0 then
		msg ..= ' + ' .. tostring(gears) .. ' Gear'
	end
	if lucky > 0 then
		msg ..= ' + ' .. tostring(lucky) .. ' Lucky Ball'
	end
	Game.toast(player, 'Landmark discovered! ' .. msg, 'gold')
	Game.sync(player)
end

function Bonus.onJoin(player: Player, state: any)
	if state.settings and state.settings.autoDaily == true then
		if state.flags.lastDaily ~= today() then
			Live.handleClaim(player, 'daily')
		end
	end
end

function Bonus.handle(player: Player, action: any, a: any)
	if type(action) ~= 'string' then
		return
	end
	local state = Data.get(player)
	if not state then
		return
	end
	if action == 'base_upgrade' then
		upgradeBase(player, state)
	elseif action == 'daily_chest' then
		claimDailyChest(player, state)
	elseif action == 'cafe' then
		visitCafe(player, state)
	elseif action == 'toybox' then
		visitToybox(player, state)
	elseif action == 'supply' then
		openSupply(player, state)
	elseif action == 'parade' then
		startParade(player, state)
	elseif action == 'meteor' then
		callMeteor(player, state)
	elseif action == 'lucky_cat' then
		petLuckyCat(player, state)
	elseif action == 'landmark' then
		discoverLandmark(player, state, a)
	end
end

return Bonus
