--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')
local Players = game:GetService('Players')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras
local WorldCfg = require(Config:WaitForChild('World'))

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)
local Guild = require(script.Parent.Guild)
local Social = require(script.Parent.Social)
local Bonus = require(script.Parent.Bonus)
local Abilities = require(script.Parent.Abilities)
local Expeditions = require(script.Parent.Expeditions)

local Meta = {}

local function ensureSeason(state: any)
	local idx = Formula.seasonIndex()
	if not state.season or state.season.id ~= idx then
		state.season = { id = idx, xp = 0, claimed = {}, premium = false }
	end
	return state.season
end

local function buyBuilding(player: Player, state: any, id: any)
	if type(id) ~= 'string' or not table.find(Extras.buildingsOrder, id) then
		return
	end
	local def = ExtrasAny.buildings[id]
	if not def then
		return
	end
	local level = Formula.buildingLevel(state, id)
	local cost = Formula.buildingCost(id, level)
	if not cost then
		Game.toast(player, def.name .. ' is maxed out')
		return
	end
	if state.coins < cost then
		Game.toast(player, 'Not enough coins', 'warn')
		return
	end
	state.coins -= cost
	state.buildings = state.buildings or {}
	state.buildings[id] = level + 1
	state.stats.upgrades += 1
	Game.bumpQuest(state, 'upgrades', 1)
	Game.toast(player, def.name .. ' built to Lv ' .. tostring(level + 1), 'good')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function buyDecor(player: Player, state: any, itemId: any)
	if type(itemId) ~= 'string' then
		return
	end
	local item: any = nil
	for _, entry in ExtrasAny.decor.items do
		if entry.id == itemId then
			item = entry
		end
	end
	if not item then
		return
	end
	state.decor = state.decor or { owned = {}, slots = {} }
	state.decor.owned = state.decor.owned or {}
	if state.decor.owned[item.id] then
		Game.toast(player, 'You already own ' .. item.name)
		return
	end
	if state.coins < item.cost then
		Game.toast(player, 'Not enough coins', 'warn')
		return
	end
	state.coins -= item.cost
	state.decor.owned[item.id] = true
	Game.toast(player, item.name .. ' unlocked! Place it on a decor slot', 'good')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function placeDecor(player: Player, state: any, slot: any, itemId: any)
	local allowed = Formula.decorSlots(state)
	if type(slot) ~= 'number' or slot % 1 ~= 0 or slot < 1 or slot > allowed then
		return
	end
	state.decor = state.decor or { owned = {}, slots = {} }
	state.decor.owned = state.decor.owned or {}
	state.decor.slots = state.decor.slots or {}
	if type(itemId) ~= 'string' or itemId == '' then
		state.decor.slots[slot] = nil
	else
		if not state.decor.owned[itemId] then
			return
		end
		for other = 1, allowed do
			if other ~= slot and state.decor.slots[other] == itemId then
				state.decor.slots[other] = nil
			end
		end
		state.decor.slots[slot] = itemId
	end
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function claimAchievement(player: Player, state: any, id: any)
	if type(id) ~= 'string' then
		return
	end
	local def: any = nil
	for _, entry in ExtrasAny.achievements do
		if entry.id == id then
			def = entry
		end
	end
	if not def then
		return
	end
	state.flags.achClaimed = state.flags.achClaimed or {}
	if state.flags.achClaimed[id] then
		return
	end
	if Formula.achievementValue(state, def.stat) < def.goal then
		Game.toast(player, 'Not finished yet', 'warn')
		return
	end
	state.flags.achClaimed[id] = true
	state.coins += def.coins or 0
	if def.gears then
		state.gears = (state.gears or 0) + def.gears
	end
	Game.toast(player, 'Achievement: ' .. def.name, 'good')
	Game.sync(player)
end

local function claimSeason(player: Player, state: any, rawTier: any)
	local tier = math.floor(tonumber(rawTier) or 0)
	if tier < 1 or tier > Extras.season.tiers then
		return
	end
	local season = ensureSeason(state)
	if season.xp < tier * Extras.season.xpPerTier then
		Game.toast(player, 'Reach tier ' .. tostring(tier) .. ' first', 'warn')
		return
	end
	season.claimed = season.claimed or {}
	local key = tostring(tier)
	if season.claimed[key] then
		return
	end
	season.claimed[key] = true
	local coins = 400 * tier
	state.coins += coins
	local gears = 0
	if season.premium then
		gears = if tier % 5 == 0 then 2 else 1
		state.gears = (state.gears or 0) + gears
	end
	Game.toast(player, 'Season tier ' .. tostring(tier) .. ' claimed! +' .. Format.num(coins) .. ' coins', 'good')
	Game.sync(player)
end

local function buySeasonPremium(player: Player, state: any)
	local season = ensureSeason(state)
	if season.premium then
		Game.toast(player, 'Season pass already active')
		return
	end
	if state.coins < Extras.season.premiumCost then
		Game.toast(player, 'Not enough coins', 'warn')
		return
	end
	state.coins -= Extras.season.premiumCost
	season.premium = true
	Game.toast(player, 'Season pass unlocked! Extra gears on every tier', 'good')
	Game.sync(player)
end

local function buyBoost(player: Player, state: any, id: any)
	if type(id) ~= 'string' then
		return
	end
	local item: any = nil
	for _, entry in ExtrasAny.boosts.items do
		if entry.id == id then
			item = entry
		end
	end
	if not item then
		return
	end
	if state.coins < item.cost then
		Game.toast(player, 'Not enough coins', 'warn')
		return
	end
	if item.kind == 'luckyball' and state.luckyBalls >= Formula.luckyCap(state) then
		Game.toast(player, 'Your Lucky Balls are already full', 'warn')
		return
	end
	state.coins -= item.cost
	local now = os.time()
	if item.kind == 'coins' then
		state.boosts.coinsUntil = math.max(state.boosts.coinsUntil or 0, now) + item.seconds
	elseif item.kind == 'luck' then
		state.boosts.luckUntil = math.max(state.boosts.luckUntil or 0, now) + item.seconds
	elseif item.kind == 'golden' then
		state.boosts.goldenUntil = math.max(state.boosts.goldenUntil or 0, now) + item.seconds
	elseif item.kind == 'speed' then
		state.boosts.speedUntil = math.max(state.boosts.speedUntil or 0, now) + item.seconds
	elseif item.kind == 'mutation' then
		state.boosts.mutationUntil = math.max(state.boosts.mutationUntil or 0, now) + item.seconds
	elseif item.kind == 'affinity' then
		local cap = ExtrasAny.affinity.maxLevel * ExtrasAny.affinity.pointsPerLevel
		for _, entry in state.pets do
			entry.affinity = math.min(cap, (entry.affinity or 0) + 6)
		end
	elseif item.kind == 'luckyball' then
		state.luckyBalls = math.min(Formula.luckyCap(state), state.luckyBalls + 1)
	end
	Game.toast(player, item.name .. ' activated! ' .. item.desc, 'good')
	Game.sync(player)
end

local function buyTheme(player: Player, state: any, id: any)
	if type(id) ~= 'string' or not table.find(ExtrasAny.themes.order, id) then
		return
	end
	local def = ExtrasAny.themes.defs[id]
	if not def then
		return
	end
	state.flags.themes = state.flags.themes or {}
	if state.flags.themes[id] then
		return
	end
	if state.coins < def.cost then
		Game.toast(player, 'Not enough coins', 'warn')
		return
	end
	state.coins -= def.cost
	state.flags.themes[id] = true
	state.flags.skin = id
	Game.toast(player, def.name .. ' unlocked and equipped!', 'good')
	World.updateBase(player.UserId, state, true)
	Game.sync(player)
end

local function equipTheme(player: Player, state: any, id: any)
	if type(id) ~= 'string' then
		return
	end
	if id == '' or id == 'Day' then
		state.flags.skin = ''
		Game.toast(player, 'Classic base theme equipped', 'info')
	else
		if not table.find(ExtrasAny.themes.order, id) then
			return
		end
		state.flags.themes = state.flags.themes or {}
		if not state.flags.themes[id] then
			return
		end
		state.flags.skin = id
		Game.toast(player, ExtrasAny.themes.defs[id].name .. ' equipped', 'good')
	end
	World.updateBase(player.UserId, state, true)
	Game.sync(player)
end

local function ascend(player: Player, state: any)
	if Formula.launcherLevel(state.launcher) < 10 then
		Game.toast(player, 'Reach launcher level 10 to Ascend', 'warn')
		return
	end
	state.ascension = (state.ascension or 0) + 1
	state.pets = {}
	state.coins = 600
	state.gears = 0
	state.launcher = { tier = 1, luckLvl = 1, speedLvl = 1, valueLvl = 1 }
	state.parts = {
		{ id = 'domino', pad = 1, level = 1 },
		{ id = 'trampoline', pad = 2, level = 1 },
	}
	state.penLvl = 1
	state.luckyBalls = 1
	state.stats.pity = 0
	state.flags.companion = { petId = '', mutation = '' }
	local character = player.Character
	if character then
		character:SetAttribute('Companion', '')
	end
	Game.toast(player, 'Ascended to level ' .. tostring(state.ascension) .. '! +10% coins and luck forever', 'good')
	if Game.remotes then
		Game.remotes.Announce:FireAllClients({
			text = string.format('%s ascended to Ascension %d!', player.DisplayName, state.ascension),
			rarity = 'Secret',
		})
	end
	World.updateBase(player.UserId, state)
	Game.sync(player)
	Game.addSeasonXp(state, Extras.season.xp.quest)
end

local function startGauntlet(player: Player, state: any)
	local now = os.time()
	if (state.flags.gauntletEnd or 0) > now then
		Game.toast(player, 'Gauntlet already running!', 'info')
		return
	end
	if now - (state.flags.lastGauntlet or 0) < ExtrasAny.gauntlet.cooldown then
		Game.toast(player, 'Gauntlet recharging', 'warn')
		return
	end
	state.flags.lastGauntlet = now
	state.flags.gauntletEnd = now + ExtrasAny.gauntlet.duration
	local session = Data.session(player)
	if session then
		session.gauntletLaunches = 0
	end
	Game.toast(player, 'GAUNTLET! Boosted launches for ' .. tostring(ExtrasAny.gauntlet.duration) .. ' seconds!', 'gold')
	Game.sync(player)
end

local function moveDecor(player: Player, state: any, slot: any, dir: any)
	local allowed = Formula.decorSlots(state)
	if type(slot) ~= 'number' or slot % 1 ~= 0 or slot < 1 or slot > allowed or type(dir) ~= 'string' then
		return
	end
	state.decor = state.decor or { owned = {}, slots = {}, pos = {} }
	state.decor.pos = state.decor.pos or {}
	local pos = state.decor.pos[slot] or { x = 0, z = 0, rot = 0 }
	local x = tonumber(pos.x) or 0
	local z = tonumber(pos.z) or 0
	local rot = tonumber(pos.rot) or 0
	local rotStep = math.pi / 12
	if dir == 'x+' then
		x += 1
	elseif dir == 'x-' then
		x -= 1
	elseif dir == 'z+' then
		z += 1
	elseif dir == 'z-' then
		z -= 1
	elseif dir == 'rot+' then
		rot = (rot + rotStep) % (math.pi * 2)
	elseif dir == 'rot-' then
		rot = (rot - rotStep) % (math.pi * 2)
	elseif dir == 'rot' then
		rot = (rot + math.pi / 4) % (math.pi * 2)
	else
		return
	end
	local limit = WorldCfg.islandSize / 2 - 22
	x = math.clamp(math.floor(x + 0.5), -limit, limit)
	z = math.clamp(math.floor(z + 0.5), -limit, limit)
	state.decor.pos[slot] = { x = x, z = z, rot = rot }
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function sendGift(player: Player, state: any, targetUserId: any)
	if type(targetUserId) ~= 'number' or targetUserId == player.UserId then
		return
	end
	local giftDef = ExtrasAny.gifts
	local now = os.time()
	if now - (state.flags.lastGift or 0) < giftDef.cooldown then
		Game.toast(player, 'Gift recharging', 'warn')
		return
	end
	if state.coins < giftDef.coinCost then
		Game.toast(player, 'Not enough coins to send a gift', 'warn')
		return
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then
		Game.toast(player, 'That player is no longer here', 'warn')
		return
	end
	local targetState = Data.get(target)
	if not targetState then
		return
	end
	state.coins -= giftDef.coinCost
	state.flags.lastGift = now
	targetState.flags.gifts = targetState.flags.gifts or {}
	table.insert(targetState.flags.gifts, { from = player.DisplayName, coins = giftDef.amount, at = now })
	Game.toast(player, 'Sent a gift to ' .. target.DisplayName, 'good')
	Game.toast(target, player.DisplayName .. ' sent you a gift! Collect it in Rewards', 'good')
	Game.sync(target)
	Game.sync(player)
end

local function saveCover(player: Player, state: any, data: any)
	if type(data) ~= 'table' then
		return
	end
	local image = if type(data.image) == 'string' then string.sub(data.image, 1, 200) else ''
	local filterName = if type(data.filter) == 'string' then string.sub(data.filter, 1, 24) else 'None'
	state.flags.cover = {
		filter = filterName,
		azimuth = tonumber(data.azimuth) or 0.6,
		elevation = tonumber(data.elevation) or 0.35,
		distance = tonumber(data.distance) or 22,
		image = image,
		at = os.time(),
	}
	Game.toast(player, 'Cover photo saved to your base sign!', 'good')
	World.updateBase(player.UserId, state, true)
	Game.sync(player)
end

function Meta.handle(player: Player, action: any, a: any, b: any)
	if type(action) ~= 'string' then
		return
	end
	local state = Data.get(player)
	if not state then
		return
	end
	if string.sub(action, 1, 6) == 'guild_' then
		Guild.handle(player, string.sub(action, 7), a, b)
		return
	end
	if string.sub(action, 1, 11) == 'expedition_' then
		Expeditions.handle(player, action, a, b)
		return
	end
	if action == 'build' then
		buyBuilding(player, state, a)
	elseif action == 'decor_buy' then
		buyDecor(player, state, a)
	elseif action == 'decor_place' then
		placeDecor(player, state, a, b)
	elseif action == 'ach' then
		claimAchievement(player, state, a)
	elseif action == 'season_claim' then
		claimSeason(player, state, a)
	elseif action == 'season_premium' then
		buySeasonPremium(player, state)
	elseif action == 'ascend' then
		ascend(player, state)
	elseif action == 'boost' then
		buyBoost(player, state, a)
	elseif action == 'theme_buy' then
		buyTheme(player, state, a)
	elseif action == 'theme_equip' then
		equipTheme(player, state, a)
	elseif action == 'gauntlet' then
		startGauntlet(player, state)
	elseif action == 'decor_move' then
		moveDecor(player, state, a, b)
	elseif action == 'gift' then
		sendGift(player, state, a)
	elseif action == 'guest' then
		Social.handleGuest(player, a, b)
	elseif action == 'cover_save' then
		saveCover(player, state, a)
	elseif action == 'base_upgrade' or action == 'daily_chest' or action == 'cafe' or action == 'toybox' or action == 'supply' or action == 'parade' or action == 'meteor' or action == 'lucky_cat' then
		Bonus.handle(player, action, a)
	elseif action == 'ability' then
		Abilities.use(player)
	end
end

return Meta
