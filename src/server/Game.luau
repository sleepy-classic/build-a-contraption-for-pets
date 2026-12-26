--!strict

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local Rarities = require(Config:WaitForChild('Rarities'))
local LiveConfig = require(Config:WaitForChild('Live'))
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras
local Parts = require(Config:WaitForChild('Parts'))
local WorldCfg = require(Config:WaitForChild('World'))

local Data = require(script.Parent.Data)
local World = require(script.Parent.World)

local Game = {
	remotes = nil :: any,
	eventState = nil :: any,
	weather = nil :: any,
	lastAnnounceAt = 0,
}

function Game.env(player: Player): any
	local state = Data.get(player)
	local session = Data.session(player)
	if not state then
		return { eventLuck = 1, eventCoins = 1, extraLuck = 1, extraCoins = 1 }
	end
	local now = os.time()
	local env = { eventLuck = 1, eventCoins = 1, extraLuck = 1, extraCoins = 1 }
	local ev = Game.eventState
	if ev and ev.def and os.clock() < ev.endsAtClock then
		env.eventLuck = ev.def.luckMult or 1
		env.eventCoins = ev.def.coinsMult or 1
	end
	local weather = Game.weather
	if weather then
		env.extraLuck *= weather.luck or 1
		env.extraCoins *= weather.coins or 1
	end
	local boosts = state.boosts
	if (boosts.goldenUntil or 0) > now then
		env.extraCoins *= 3
	end
	if (boosts.coinsUntil or 0) > now then
		env.extraCoins *= 2
	end
	if (boosts.luckUntil or 0) > now then
		env.extraLuck *= 2
	end
	local bonus = 0
	if session then
		bonus += math.min(LiveConfig.bonuses.friendMax, LiveConfig.bonuses.friend * (session.friends or 0))
		if session.group then
			bonus += LiveConfig.bonuses.group
		end
		if session.premium then
			bonus += LiveConfig.bonuses.premium
		end
	end
	env.extraLuck *= 1 + bonus
	return env
end

function Game.sync(player: Player)
	if not Game.remotes then
		return
	end
	local state = Data.get(player)
	if not state then
		return
	end
	Game.remotes.StateSync:FireClient(player, {
		state = state,
		env = Game.env(player),
		weather = Game.weather,
		now = os.time(),
	})
end

function Game.toast(player: Player, text: string, kind: string?)
	if not Game.remotes then
		return
	end
	Game.remotes.Toast:FireClient(player, { text = text, kind = kind or 'info' })
end

function Game.announce(player: Player, petName: string, rarityName: string)
	if not Game.remotes then
		return
	end
	local now = os.clock()
	if now - Game.lastAnnounceAt < 20 then
		return
	end
	Game.lastAnnounceAt = now
	Game.remotes.Announce:FireAllClients({
		text = string.format('%s pulled %s (%s)!', player.DisplayName, petName, rarityName),
		rarity = rarityName,
	})
end

function Game.ensureQuests(state: any, userId: number): any
	local today = os.date('!%Y-%m-%d')
	local existing = state.flags.quests
	if existing and existing.date == today then
		return existing
	end
	local key = today .. ':' .. tostring(userId)
	local seed = 5381
	for i = 1, #key do
		seed = (seed * 33 + string.byte(key, i)) % 2147483647
	end
	local indices: { number } = {}
	for i = 1, #LiveConfig.quests do
		indices[i] = i
	end
	for i = #indices, 2, -1 do
		seed = (seed * 16807) % 2147483647
		local j = (seed % i) + 1
		indices[i], indices[j] = indices[j], indices[i]
	end
	local items = {}
	for i = 1, math.min(3, #indices) do
		local def = LiveConfig.quests[indices[i]]
		items[i] = { id = def.id, progress = 0, claimed = false }
	end
	local quests = { date = today, items = items, allClaimed = false }
	state.flags.quests = quests
	return quests
end

function Game.bumpQuest(state: any, stat: string, amount: number)
	local quests = state.flags.quests
	if not quests then
		return
	end
	for _, item in quests.items do
		local def = LiveConfig.questById[item.id]
		if def and def.stat == stat and not item.claimed then
			item.progress = math.min(def.goal, item.progress + amount)
		end
	end
end

function Game.updateLucky(state: any)
	local now = os.time()
	local cap = Formula.luckyCap(state)
	local interval = LiveConfig.luckyBall.interval / Formula.luckyRate(state)
	if state.luckyBalls >= cap then
		state.luckyAt = now
		return
	end
	local elapsed = now - (state.luckyAt or now)
	if elapsed < interval then
		return
	end
	local gained = math.min(cap - state.luckyBalls, math.floor(elapsed / interval))
	if gained > 0 then
		state.luckyBalls += gained
		state.luckyAt = (state.luckyAt or now) + gained * interval
	end
	if state.luckyBalls >= cap then
		state.luckyAt = now
	end
end

function Game.refreshSocial(player: Player)
	local session = Data.session(player)
	if not session then
		return
	end
	task.spawn(function()
		local friends = 0
		for _, other in Players:GetPlayers() do
			if other ~= player then
				local ok, isFriend = pcall(function()
					return player:IsFriendsWithAsync(other.UserId)
				end)
				if ok and isFriend then
					friends += 1
				end
			end
		end
		local group = false
		if LiveConfig.groupId and LiveConfig.groupId > 0 then
			local ok, inGroup = pcall(function()
				return player:IsInGroupAsync(LiveConfig.groupId)
			end)
			group = ok and inGroup == true
		end
		local current = Data.session(player)
		if current then
			current.friends = friends
			current.group = group
			current.premium = player.MembershipType == Enum.MembershipType.Premium
			Game.sync(player)
		end
	end)
end

function Game.grantPart(player: Player, state: any, partId: string)
	local def = Parts.byId[partId]
	if not def then
		return
	end
	local used: { [number]: boolean } = {}
	for _, part in state.parts do
		used[part.pad] = true
	end
	for pad = 1, WorldCfg.padCount do
		if not used[pad] then
			table.insert(state.parts, { id = partId, pad = pad, level = 1 })
			World.updateBase(player.UserId, state, true)
			return
		end
	end
	state.coins += def.cost
end

function Game.rollTrait(): string?
	if math.random() >= ExtrasAny.traits.chance then
		return nil
	end
	local order = ExtrasAny.traits.order
	return order[math.random(1, #order)]
end

function Game.rollPersona(): string?
	if math.random() >= ExtrasAny.personalities.chance then
		return nil
	end
	local order = ExtrasAny.personalities.order
	return order[math.random(1, #order)]
end

function Game.bumpCombo(state: any)
	local stats = state.stats
	local now = os.time()
	local last = stats.comboAt or 0
	if now - last <= ExtrasAny.combo.window then
		stats.combo = math.min(ExtrasAny.combo.max, (stats.combo or 0) + 1)
	else
		stats.combo = 1
	end
	stats.comboAt = now
	if stats.combo > (stats.comboBest or 0) then
		stats.comboBest = stats.combo
	end
end

function Game.addSeasonXp(state: any, amount: number)
	local idx = Formula.seasonIndex()
	if not state.season or state.season.id ~= idx then
		state.season = { id = idx, xp = 0, claimed = {}, premium = false }
	end
	state.season.xp += amount
end

function Game.resolveHatch(player: Player, entry: any, choice: string): any
	local state = Data.get(player)
	if not state then
		return { status = 'none' }
	end
	local petId = entry.petId
	local rarity = entry.rarity
	local mutation = entry.mutation
	state.flags.hatchLog = state.flags.hatchLog or {}
	table.insert(state.flags.hatchLog, 1, { petId = petId, rarity = rarity, mutation = mutation, at = os.time() })
	while #state.flags.hatchLog > ExtrasAny.bonus.hatchLogMax do
		table.remove(state.flags.hatchLog)
	end
	state.stats.hatches = (state.stats.hatches or 0) + 1
	state.index[petId] = state.index[petId] or { count = 0, mutated = false }
	local idx = state.index[petId]
	idx.count += 1
	if mutation then
		idx.mutated = true
	end

	local rarityDef = Rarities.defs[rarity]
	state.stats.petsCaught += 1
	if rarityDef then
		if rarityDef.index > (state.stats.bestRarity or 0) then
			state.stats.bestRarity = rarityDef.index
		end
		if rarityDef.index >= 3 then
			state.stats.rarePlus += 1
			Game.bumpQuest(state, 'rarePlus', 1)
		end
		if rarityDef.index >= 4 then
			state.stats.epicPlus += 1
			Game.bumpQuest(state, 'epicPlus', 1)
		end
	end
	if mutation then
		state.stats.mutated += 1
		Game.bumpQuest(state, 'mutated', 1)
	end

	local value = Formula.sellValue(rarity, mutation)
	if choice == 'sell' then
		state.coins += value
		state.stats.sold = (state.stats.sold or 0) + 1
		return { status = 'sold', coins = value, count = 0 }
	end

	if state.settings and state.settings.autoSellDupes == true then
		for _, existing in state.pets do
			if existing.petId == petId and existing.mutation == mutation then
				state.coins += value
				state.stats.sold = (state.stats.sold or 0) + 1
				return { status = 'sold', coins = value, count = 0 }
			end
		end
	end

	if Formula.penUsed(state) >= Formula.penCapacity(state) then
		state.coins += value
		Game.toast(player, 'Base is full, sold for ' .. Format.num(value) .. ' coins', 'info')
		return { status = 'sold', coins = value, full = true, count = 0 }
	end

	for _, existing in state.pets do
		if existing.petId == petId and existing.mutation == mutation then
			existing.count += 1
			return { status = 'dup', count = existing.count, trait = existing.trait }
		end
	end

	local trait = entry.trait
	if trait == nil then
		trait = Game.rollTrait()
	end
	if trait == false then
		trait = nil
	end
	table.insert(state.pets, {
		petId = petId,
		rarity = rarity,
		mutation = mutation,
		count = 1,
		grow = 0,
		trait = trait,
		persona = entry.persona or Game.rollPersona(),
		evo = 0,
		affinity = 0,
	})
	return { status = 'new', count = 1, trait = trait }
end

function Game.grantPet(state: any, petId: string, rarity: string, mutation: string?, grow: number?, trait: any?): string
	state.index[petId] = state.index[petId] or { count = 0, mutated = false }
	local idx = state.index[petId]
	idx.count += 1
	if mutation then
		idx.mutated = true
	end
	for _, entry in state.pets do
		if entry.petId == petId and entry.mutation == mutation then
			entry.count += 1
			if grow and grow > (entry.grow or 0) then
				entry.grow = grow
			end
			return 'dup'
		end
	end
	if Formula.penUsed(state) < Formula.penCapacity(state) then
		local chosen = if trait == nil then Game.rollTrait() elseif trait == false then nil else trait
		table.insert(state.pets, {
			petId = petId,
			rarity = rarity,
			mutation = mutation,
			count = 1,
			grow = grow or 0,
			trait = chosen,
			persona = Game.rollPersona(),
			evo = 0,
			affinity = 0,
		})
		return 'new'
	end
	state.coins += Formula.sellValue(rarity, mutation)
	return 'sold'
end

function Game.addPet(player: Player, petId: string, rarity: string, mutation: string?): any
	return Game.resolveHatch(player, { petId = petId, rarity = rarity, mutation = mutation }, 'place')
end

function Game.statValue(state: any, stat: string): number
	if stat == 'petsOwned' or stat == 'discoveries' or stat == 'gears' or stat == 'ascension' then
		return Formula.achievementValue(state, stat)
	end
	return state.stats[stat] or 0
end

function Game.contractDef(id: string): any?
	for _, def in ExtrasAny.contracts.defs do
		if def.id == id then
			return def
		end
	end
	return nil
end

function Game.ensureContracts(state: any, userId: number): any
	local today = os.date('!%Y-%m-%d')
	local existing = state.flags.contracts
	if existing and existing.date == today then
		return existing
	end
	local key = today .. ':c:' .. tostring(userId)
	local seed = 7919
	for i = 1, #key do
		seed = (seed * 33 + string.byte(key, i)) % 2147483647
	end
	local defs = ExtrasAny.contracts.defs
	local indices: { number } = {}
	for i = 1, #defs do
		indices[i] = i
	end
	for i = #indices, 2, -1 do
		seed = (seed * 16807) % 2147483647
		local j = (seed % i) + 1
		indices[i], indices[j] = indices[j], indices[i]
	end
	local items = {}
	local count = math.min(ExtrasAny.contracts.count, #defs)
	for i = 1, count do
		local def = defs[indices[i]]
		items[i] = { id = def.id, base = Game.statValue(state, def.stat), claimed = false }
	end
	local contracts = { date = today, items = items }
	state.flags.contracts = contracts
	return contracts
end

function Game.contractProgress(state: any, item: any): number
	local def = Game.contractDef(item.id)
	if not def then
		return 0
	end
	return math.clamp(Game.statValue(state, def.stat) - (item.base or 0), 0, def.goal)
end

function Game.applyAffinity(state: any)
	local now = os.time()
	local last = tonumber(state.flags.affinityAt) or now
	local hours = math.max(0, now - last) / 3600
	local points = math.floor(hours * ExtrasAny.affinity.pointsPerHour)
	state.flags.affinityAt = now
	if points <= 0 then
		return
	end
	local cap = ExtrasAny.affinity.maxLevel * ExtrasAny.affinity.pointsPerLevel
	for _, entry in state.pets do
		entry.affinity = math.min(cap, (entry.affinity or 0) + points)
	end
end

function Game.start()
	task.spawn(function()
		local ticks = 0
		while true do
			task.wait(1)
			ticks += 1
			for _, player in Players:GetPlayers() do
				local state = Data.get(player)
				if state then
					Game.updateLucky(state)
					local cps = Formula.cps(state, Game.env(player))
					if cps > 0 then
						state.coins += cps
					end
					if ticks % 2 == 0 then
						Game.sync(player)
					end
					local session = Data.session(player)
					if session then
						local gEnd = state.flags.gauntletEnd or 0
						if gEnd > 0 and os.time() >= gEnd then
							local launches = session.gauntletLaunches or 0
							state.flags.gauntletEnd = 0
							session.gauntletLaunches = 0
							local reward = launches * ExtrasAny.gauntlet.coinsPerLaunch + ExtrasAny.gauntlet.bonusCoins
							local gears = math.floor(launches / 10) * ExtrasAny.gauntlet.gearsPerTen
							state.coins += reward
							state.gears = (state.gears or 0) + gears
							if launches > (state.stats.gauntletBest or 0) then
								state.stats.gauntletBest = launches
							end
							state.stats.gauntletRuns = (state.stats.gauntletRuns or 0) + 1
							Game.toast(player, 'Gauntlet over: ' .. tostring(launches) .. ' launches! +' .. Format.num(reward) .. ' coins', 'good')
							Game.sync(player)
						end
					end
					if (state.stats.combo or 0) > 0 and os.time() - (state.stats.comboAt or 0) > ExtrasAny.combo.window then
						state.stats.combo = 0
					end
				end
			end
			if ticks % 900 == 0 then
				for _, player in Players:GetPlayers() do
					local state = Data.get(player)
					if state then
						local cap = ExtrasAny.affinity.maxLevel * ExtrasAny.affinity.pointsPerLevel
						for _, entry in state.pets do
							entry.affinity = math.min(cap, (entry.affinity or 0) + 1)
						end
					end
				end
			end
			if ticks % 30 == 0 then
				for _, player in Players:GetPlayers() do
					Data.save(player)
				end
			end
			if ticks % 40 == 0 then
				for _, player in Players:GetPlayers() do
					local state = Data.get(player)
					if state and state.buildings and (state.buildings.feeder or 0) > 0 then
						local picked = nil
						for _, pet in state.pets do
							if (pet.grow or 0) < Extras.grow.max and (picked == nil or (pet.grow or 0) < (picked.grow or 0)) then
								picked = pet
							end
						end
						if picked then
							picked.grow = (picked.grow or 0) + 1
							state.stats.feeds += 1
							World.updateBase(player.UserId, state)
							Game.sync(player)
						end
					end
				end
			end
			if ticks % ExtrasAny.bonus.autoFeed.interval == 0 then
				for _, player in Players:GetPlayers() do
					local state = Data.get(player)
					if state and state.settings and state.settings.autoFeed == true then
						local picked = nil
						for _, pet in state.pets do
							if (pet.grow or 0) < Extras.grow.max and (picked == nil or (pet.grow or 0) < (picked.grow or 0)) then
								picked = pet
							end
						end
						if picked then
							local cost = Formula.feedCost(picked.rarity, picked.grow or 0)
							if cost and state.coins >= cost then
								state.coins -= cost
								picked.grow = (picked.grow or 0) + 1
								state.stats.feeds += 1
								World.updateBase(player.UserId, state)
								Game.sync(player)
							end
						end
					end
				end
			end
			if ticks % ExtrasAny.bonus.well.seconds == 0 then
				for _, player in Players:GetPlayers() do
					local state = Data.get(player)
					if state then
						local level = Formula.buildingLevel(state, 'well')
						if level > 0 then
							local coins = math.floor(level * ExtrasAny.bonus.well.coinsPerLevel * Formula.buildingBoost(state))
							state.coins += coins
							Game.toast(player, 'Wishing Well tossed up ' .. Format.num(coins) .. ' coins', 'good')
							Game.sync(player)
						end
					end
				end
			end
			if ticks % ExtrasAny.bonus.well.affinityEvery == 0 then
				for _, player in Players:GetPlayers() do
					local state = Data.get(player)
					if state and Formula.buildingLevel(state, 'well') > 0 then
						local cap = ExtrasAny.affinity.maxLevel * ExtrasAny.affinity.pointsPerLevel
						for _, entry in state.pets do
							entry.affinity = math.min(cap, (entry.affinity or 0) + 1)
						end
					end
				end
			end
		end
	end)
end

return Game
