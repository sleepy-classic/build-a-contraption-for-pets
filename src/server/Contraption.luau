--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local Launchers = require(Config:WaitForChild('Launchers'))
local Parts = require(Config:WaitForChild('Parts'))
local WorldCfg = require(Config:WaitForChild('World'))
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local Contraption = {}

local function allowRequest(session: any): boolean
	local now = os.clock()
	if now - (session.windowStart or 0) > 1 then
		session.windowStart = now
		session.windowCount = 0
	end
	if (session.windowCount or 0) >= 10 then
		print('[Rate] upgrade/part request rejected')
		return false
	end
	session.windowCount = (session.windowCount or 0) + 1
	return true
end

function Contraption.handleUpgrade(player: Player, stat: any)
	local state = Data.get(player)
	local session = Data.session(player)
	if not state or not session then
		return
	end
	if type(stat) ~= 'string' or not allowRequest(session) then
		return
	end

	if stat == 'tier' then
		local nextTier = state.launcher.tier + 1
		local tier = Launchers.tiers[nextTier]
		if not tier then
			Game.toast(player, 'Every launcher is already yours')
			return
		end
		if state.coins < tier.cost then
			Game.toast(player, 'Not enough coins', 'warn')
			return
		end
		state.coins -= tier.cost
		state.launcher.tier = nextTier
		state.unlockedTiers[nextTier] = true
		state.stats.upgrades += 1
		Game.bumpQuest(state, 'upgrades', 1)
		Game.toast(player, tier.name .. ' unlocked!', 'good')
		World.updateBase(player.UserId, state, true)
		Game.sync(player)
		return
	end

	if stat == 'luck' or stat == 'speed' or stat == 'value' then
		local key = stat .. 'Lvl'
		local level = state.launcher[key]
		local cost = Formula.upgradeCost(stat, level)
		if not cost then
			Game.toast(player, 'That upgrade is maxed out')
			return
		end
		if state.coins < cost then
			Game.toast(player, 'Not enough coins', 'warn')
			return
		end
		state.coins -= cost
		state.launcher[key] = level + 1
		state.stats.upgrades += 1
		Game.bumpQuest(state, 'upgrades', 1)
		World.updateBase(player.UserId, state, true)
		Game.sync(player)
		return
	end

	if stat == 'pen' then
		local level = state.penLvl or 1
		local cost = Formula.upgradeCost('pen', level)
		if not cost then
			Game.toast(player, 'The pen is maxed out')
			return
		end
		if state.coins < cost then
			Game.toast(player, 'Not enough coins', 'warn')
			return
		end
		state.coins -= cost
		state.penLvl = level + 1
		state.stats.upgrades += 1
		Game.bumpQuest(state, 'upgrades', 1)
		Game.toast(player, 'Pen capacity: ' .. tostring(Formula.penCapacity(state)), 'good')
		Game.sync(player)
		return
	end

	if stat == 'multi' then
		local cost = Formula.multiLaunchCost(state)
		if not cost then
			Game.toast(player, 'Multi-Launch is maxed out')
			return
		end
		if state.coins < cost then
			Game.toast(player, 'Not enough coins', 'warn')
			return
		end
		state.coins -= cost
		state.multiLvl = (state.multiLvl or 0) + 1
		state.stats.upgrades += 1
		Game.bumpQuest(state, 'upgrades', 1)
		Game.toast(player, 'Multi-Launch: ' .. tostring(Formula.multiLaunches(state)) .. ' pets per launch!', 'good')
		Game.sync(player)
		return
	end

	if stat == 'offline' then
		local cost = Formula.offlineUpgradeCost(state)
		if not cost then
			Game.toast(player, 'Offline earnings are maxed out')
			return
		end
		if state.coins < cost then
			Game.toast(player, 'Not enough coins', 'warn')
			return
		end
		state.coins -= cost
		state.offlineLvl = (state.offlineLvl or 0) + 1
		state.stats.upgrades += 1
		Game.bumpQuest(state, 'upgrades', 1)
		Game.toast(player, 'Offline earnings: up to ' .. tostring(Formula.offlineCapSeconds(state) / 3600) .. ' hours', 'good')
		Game.sync(player)
		return
	end

	if stat == 'deck' then
		if (state.deck or 0) > 0 then
			Game.toast(player, 'Second deck already built', 'info')
			return
		end
		local cost = ExtrasAny.deck.cost
		if state.coins < cost then
			Game.toast(player, 'Not enough coins', 'warn')
			return
		end
		state.coins -= cost
		state.deck = 1
		state.stats.upgrades += 1
		Game.bumpQuest(state, 'upgrades', 1)
		Game.toast(player, 'Second sky deck built! +' .. tostring(ExtrasAny.deck.penBonus) .. ' pen space', 'good')
		World.updateBase(player.UserId, state, true)
		Game.sync(player)
		return
	end
end

function Contraption.handlePart(player: Player, payload: any)
	local state = Data.get(player)
	local session = Data.session(player)
	if not state or not session then
		return
	end
	if type(payload) ~= 'table' or not allowRequest(session) then
		return
	end
	local action = payload.action
	local padId = payload.padId
	if type(padId) ~= 'number' or padId % 1 ~= 0 or padId < 1 or padId > WorldCfg.padCount then
		return
	end

	local function partOnPad(pad: number): (any, number?)
		for index, part in state.parts do
			if part.pad == pad then
				return part, index
			end
		end
		return nil, nil
	end

	if action == 'place' then
		local partId = payload.partId
		local def = if type(partId) == 'string' then Parts.byId[partId] else nil
		if not def then
			return
		end
		if partOnPad(padId) then
			Game.toast(player, 'That pad is already taken')
			return
		end
		local cost = Formula.partCost(def.id, 1) or 0
		if state.coins < cost then
			Game.toast(player, 'Not enough coins', 'warn')
			return
		end
		state.coins -= cost
		table.insert(state.parts, { id = def.id, pad = padId, level = 1 })
		state.stats.partsPlaced += 1
		Game.bumpQuest(state, 'partsPlaced', 1)
		Game.toast(player, def.name .. ' placed!', 'good')
		World.updateBase(player.UserId, state, true)
		Game.sync(player)
	elseif action == 'upgrade' then
		local part = partOnPad(padId)
		if not part then
			return
		end
		local cost = Formula.partCost(part.id, part.level + 1)
		if not cost then
			Game.toast(player, 'That part is maxed out')
			return
		end
		if state.coins < cost then
			Game.toast(player, 'Not enough coins', 'warn')
			return
		end
		state.coins -= cost
		part.level += 1
		state.stats.upgrades += 1
		Game.bumpQuest(state, 'upgrades', 1)
		World.updateBase(player.UserId, state, true)
		Game.sync(player)
	elseif action == 'sell' then
		local part, index = partOnPad(padId)
		if not part or not index then
			return
		end
		local refund = Formula.partSellValue(part.id, part.level)
		state.coins += refund
		table.remove(state.parts, index)
		Game.toast(player, 'Sold for ' .. Format.num(refund) .. ' coins', 'good')
		World.updateBase(player.UserId, state, true)
		Game.sync(player)
	elseif action == 'move' then
		local fromPad = payload.fromPad
		if type(fromPad) ~= 'number' then
			return
		end
		local part = partOnPad(fromPad)
		if not part then
			return
		end
		if partOnPad(padId) then
			Game.toast(player, 'That pad is already taken')
			return
		end
		part.pad = padId
		part.buildX = nil
		part.buildZ = nil
		part.buildRot = nil
		World.updateBase(player.UserId, state, true)
		Game.sync(player)
	elseif action == 'nudge' then
		local part = partOnPad(padId)
		if not part then
			return
		end
		local dx = tonumber(payload.dx) or 0
		local dz = tonumber(payload.dz) or 0
		local drot = tonumber(payload.drot) or 0
		local base = WorldCfg.padPos(padId)
		local x = if type(part.buildX) == 'number' then part.buildX else base.X
		local z = if type(part.buildZ) == 'number' then part.buildZ else base.Z
		local rot = if type(part.buildRot) == 'number' then part.buildRot else 0
		local limit = WorldCfg.islandSize / 2 - 22
		x = math.clamp(math.floor(x + dx + 0.5), -limit, limit)
		z = math.clamp(math.floor(z + dz + 0.5), -limit, limit)
		rot = (rot + drot) % (math.pi * 2)
		part.buildX = x
		part.buildZ = z
		part.buildRot = rot
		World.updateBase(player.UserId, state, true)
		Game.sync(player)
	end
end

function Contraption.handleOverclock(player: Player)
	local state = Data.get(player)
	if not state then
		return
	end
	if not Formula.overclockReady(state) then
		Game.toast(player, 'Reach launcher level 10 to Overclock')
		return
	end
	local gears = Formula.overclockGears(state)
	local newLuck = Formula.overclockNewLuck(state, Game.env(player))
	state.gears = (state.gears or 0) + gears
	state.launcher.luckLvl = 1
	state.launcher.speedLvl = 1
	state.launcher.valueLvl = 1
	state.pets = {}
	state.stats.overclocks += 1
	Game.remotes.OverclockResult:FireClient(player, { ok = true, gears = gears, luck = newLuck })
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

return Contraption
