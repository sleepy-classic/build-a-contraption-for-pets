--!strict

local Config = script.Parent.Config
local Rarities = require(Config.Rarities)
local Parts = require(Config.Parts)
local Launchers = require(Config.Launchers)
local Live = require(Config.Live)
local Shop = require(Config.Shop)
local Mutations = require(Config.Mutations)
local Pets = require(Config.Pets)
local Extras = require(Config.Extras)
local ExtrasAny: any = Extras

local Formula = {}

export type LuckEnv = { eventLuck: number?, extraLuck: number?, eventCoins: number?, extraCoins: number? }

function Formula.luckMultFromPasses(state: any): number
	local m = 1
	local passes = state.passes or {}
	for _, pass in Shop.passes do
		if passes[pass.id] and pass.luckMult then
			m *= pass.luckMult
		end
	end
	return m
end

function Formula.coinMultFromPasses(state: any): number
	local m = 1
	local passes = state.passes or {}
	for _, pass in Shop.passes do
		if passes[pass.id] and pass.coinMult then
			m *= pass.coinMult
		end
	end
	return m
end

function Formula.gearMultFromPasses(state: any): number
	local m = 1
	local passes = state.passes or {}
	for _, pass in Shop.passes do
		if passes[pass.id] and pass.gearMult then
			m *= pass.gearMult
		end
	end
	return m
end

function Formula.luckyCap(state: any): number
	local cap = Live.luckyBall.baseCap
	local passes = state.passes or {}
	for _, pass in Shop.passes do
		if passes[pass.id] and pass.luckyCap and pass.luckyCap > cap then
			cap = pass.luckyCap
		end
	end
	return cap
end

function Formula.luckyRate(state: any): number
	local rate = 1
	local passes = state.passes or {}
	for _, pass in Shop.passes do
		if passes[pass.id] and pass.luckyRate and pass.luckyRate > rate then
			rate = pass.luckyRate
		end
	end
	return rate
end

function Formula.hasAutoLaunch(state: any): boolean
	local passes = state.passes or {}
	for _, pass in Shop.passes do
		if passes[pass.id] and pass.auto then
			return true
		end
	end
	return false
end

function Formula.skin(state: any): string
	local passes = state.passes or {}
	local best = 'Day'
	local bestIndex = 1
	for index, skinName in Shop.skinOrder do
		for _, pass in Shop.passes do
			if passes[pass.id] and pass.skin == skinName and index > bestIndex then
				bestIndex = index
				best = skinName
			end
		end
	end
	if state.flags and state.flags.skin and table.find(Shop.skinOrder, state.flags.skin) then
		local picked = table.find(Shop.skinOrder, state.flags.skin) :: number
		if picked > bestIndex then
			best = state.flags.skin
		end
	end
	return best
end

function Formula.launcherLevel(launcher: any): number
	return math.floor((launcher.luckLvl + launcher.speedLvl + launcher.valueLvl) / 3)
end

function Formula.launcherLuck(launcher: any): number
	local tier = Launchers.tiers[launcher.tier] or Launchers.tiers[1]
	return tier.baseLuck * (1 + Launchers.upgrade.luck.perLevel * (launcher.luckLvl - 1))
end

function Formula.cooldown(launcher: any, state: any?): number
	local up = Launchers.upgrade.speed
	local base = math.max(up.floor, Launchers.baseCooldown * up.factor ^ (launcher.speedLvl - 1))
	if state then
		base *= 1 - math.min(0.5, Formula.traitBonus(state, 'cooldown') + Formula.personaBonus(state, 'cooldown'))
		if state.boosts and (state.boosts.speedUntil or 0) > os.time() then
			base *= 0.75
		end
	end
	return math.max(up.floor * 0.5, base)
end

function Formula.baseLevel(state: any): number
	return math.clamp(tonumber(state.baseLevel) or 1, 1, ExtrasAny.base.maxLevel)
end

function Formula.baseTitle(state: any): string
	local titles = ExtrasAny.base.titles
	return titles[Formula.baseLevel(state)] or titles[1]
end

function Formula.baseUpgradeCost(state: any): number?
	local level = Formula.baseLevel(state)
	if level >= ExtrasAny.base.maxLevel then
		return nil
	end
	return math.floor(ExtrasAny.base.baseCost * ExtrasAny.base.costScale ^ (level - 1))
end

function Formula.buildingBoost(state: any): number
	return 1 + (Formula.baseLevel(state) - 1) * ExtrasAny.base.buildingPerLevel
end

function Formula.decorSlots(state: any): number
	local level = Formula.baseLevel(state)
	local base = ExtrasAny.decor.slots
	local cap = ExtrasAny.decor.maxSlots or base
	return math.min(cap, base + math.floor(level / ExtrasAny.base.decorSlotEvery))
end

function Formula.mutationChance(state: any): number
	local chance = Mutations.chance
	if not state then
		return chance
	end
	if state.boosts and (state.boosts.mutationUntil or 0) > os.time() then
		chance *= 2
	end
	if state.pets then
		chance += Formula.traitBonus(state, 'mutation')
	end
	if state.flags and (state.flags.meteorUntil or 0) > os.time() then
		chance += ExtrasAny.bonus.meteor.mutationBonus
	end
	return math.min(0.5, chance)
end

function Formula.valueMult(launcher: any): number
	local tier = Launchers.tiers[launcher.tier] or Launchers.tiers[1]
	return tier.income * (1 + Launchers.upgrade.value.perLevel * (launcher.valueLvl - 1))
end

function Formula.upgradeCost(stat: string, currentLevel: number): number?
	if stat == 'pen' then
		if currentLevel >= Launchers.pen.maxLevel then
			return nil
		end
		return math.floor(Launchers.pen.cost * Launchers.pen.costScale ^ (currentLevel - 1))
	end
	local up = Launchers.upgrade[stat]
	if not up or currentLevel >= Launchers.maxLevel then
		return nil
	end
	return math.floor(up.base * Launchers.costScale ^ (currentLevel - 1))
end

function Formula.tierCost(tierId: number): number?
	local tier = Launchers.tiers[tierId]
	if not tier then
		return nil
	end
	return tier.cost
end

function Formula.partCost(partId: string, level: number): number?
	local def = Parts.byId[partId]
	if not def or level > Parts.maxLevel then
		return nil
	end
	return math.floor(def.cost * Parts.costScale ^ (level - 1))
end

function Formula.partInvested(partId: string, level: number): number
	local def = Parts.byId[partId]
	if not def then
		return 0
	end
	local total = 0
	for i = 1, level do
		total += def.cost * Parts.costScale ^ (i - 1)
	end
	return total
end

function Formula.partSellValue(partId: string, level: number): number
	return math.floor(Formula.partInvested(partId, level) * Parts.sellRate)
end

function Formula.partLuckSum(state: any): number
	local sum = 0
	for _, part in state.parts do
		local def = Parts.byId[part.id]
		if def then
			sum += def.luck * part.level
		end
	end
	return sum
end

function Formula.filledPads(state: any): number
	local filled = 0
	for _, part in state.parts do
		if part.pad >= 1 and part.pad <= Parts.padCount then
			filled += 1
		end
	end
	return filled
end

function Formula.petGrowBonus(state: any): number
	local bonus = 0
	for _, entry in state.pets do
		if (entry.busy or 0) < (entry.count or 1) then
			bonus += Extras.grow.luckPerLevel * (entry.grow or 0)
		end
	end
	return bonus
end

function Formula.companionActive(state: any): any?
	local flags = state.flags
	local companion = flags and flags.companion
	if not companion or type(companion.petId) ~= 'string' or companion.petId == '' then
		return nil
	end
	for _, entry in state.pets do
		if entry.petId == companion.petId and (entry.mutation or '') == (companion.mutation or '') and (entry.busy or 0) < (entry.count or 1) then
			return entry
		end
	end
	return nil
end

function Formula.companionBonus(state: any): number
	local entry = Formula.companionActive(state)
	if not entry then
		return 0
	end
	local def = Rarities.defs[entry.rarity]
	local bonus = Extras.companion.perRarity * (if def then def.index else 1)
	if entry.mutation then
		bonus += Extras.companion.mutation
	end
	return bonus
end

function Formula.luck(state: any, env: LuckEnv?): number
	local luck = Formula.launcherLuck(state.launcher)
	luck *= 1 + 0.01 * (state.gears or 0)
	luck *= 1 + Formula.partLuckSum(state)
	if Formula.filledPads(state) >= Parts.padCount then
		luck *= 1 + Parts.synergy
	end
	luck *= Formula.luckMultFromPasses(state)
	luck *= 1 + Formula.petGrowBonus(state)
	luck *= 1 + Formula.companionBonus(state)
	if state.flags then
		luck *= 1 + (tonumber(state.flags.indexLuck) or 0)
		luck *= 1 + (tonumber(state.flags.guildBonus) or 0)
	end
	luck *= 1 + Formula.buildingLevel(state, 'shrine') * (ExtrasAny.buildings.shrine.perLevel) * Formula.buildingBoost(state)
	luck *= 1 + Formula.traitBonus(state, 'luck')
	luck *= 1 + Formula.ascensionBonus(state)
	luck *= 1 + Formula.evoBonus(state, 'luck')
	luck *= 1 + Formula.personaBonus(state, 'luck')
	luck *= 1 + Formula.setBonus(state, 'luck')
	if state.flags and (state.flags.paradeUntil or 0) > os.time() then
		luck *= ExtrasAny.bonus.parade.luckMult
	end
	local e: LuckEnv = env or {}
	luck *= e.eventLuck or 1
	luck *= e.extraLuck or 1
	return math.min(1000, luck)
end

function Formula.rarityWeights(luck: number, forced: boolean?): { [string]: number }
	local weights: { [string]: number } = {}
	for _, rarity in Rarities.order do
		local def = Rarities.defs[rarity]
		if forced and def.index < 4 then
			weights[rarity] = 0
		else
			weights[rarity] = if rarity == 'Common' then def.weight else def.weight * luck
		end
	end
	return weights
end

function Formula.odds(luck: number, forced: boolean?): { [string]: number }
	local weights = Formula.rarityWeights(luck, forced)
	local total = 0
	for _, rarity in Rarities.order do
		total += weights[rarity]
	end
	local odds: { [string]: number } = {}
	for _, rarity in Rarities.order do
		odds[rarity] = if total > 0 then weights[rarity] / total else 0
	end
	return odds
end

function Formula.rollRarity(luck: number, forced: boolean, rng: () -> number): string
	local weights = Formula.rarityWeights(luck, forced)
	local total = 0
	for _, rarity in Rarities.order do
		total += weights[rarity]
	end
	local roll = rng() * total
	local acc = 0
	for _, rarity in Rarities.order do
		acc += weights[rarity]
		if roll < acc then
			return rarity
		end
	end
	return Rarities.order[#Rarities.order]
end

function Formula.pickPet(rarity: string, unlockedTiers: { [number]: boolean }, rng: () -> number): any
	local pool = Pets.byRarity[rarity]
	local candidates = {}
	for _, pet in pool do
		if unlockedTiers[pet.tier] then
			table.insert(candidates, pet)
		end
	end
	if #candidates == 0 then
		for _, pet in pool do
			if pet.tier == 1 then
				table.insert(candidates, pet)
			end
		end
	end
	local index = math.clamp(math.floor(rng() * #candidates) + 1, 1, #candidates)
	return candidates[index]
end

function Formula.rollMutation(rng: () -> number): string?
	if rng() >= Mutations.chance then
		return nil
	end
	local total = 0
	for _, id in Mutations.order do
		total += Mutations.defs[id].weight
	end
	local roll = rng() * total
	local acc = 0
	for _, id in Mutations.order do
		acc += Mutations.defs[id].weight
		if roll < acc then
			return id
		end
	end
	return Mutations.order[#Mutations.order]
end

function Formula.rollMutationWithChance(chance: number, rng: () -> number): string?
	if rng() >= chance then
		return nil
	end
	local total = 0
	for _, id in Mutations.order do
		total += Mutations.defs[id].weight
	end
	local roll = rng() * total
	local acc = 0
	for _, id in Mutations.order do
		acc += Mutations.defs[id].weight
		if roll < acc then
			return id
		end
	end
	return Mutations.order[#Mutations.order]
end

function Formula.mutationMult(mutation: string?): number
	if mutation and Mutations.defs[mutation] then
		return Mutations.defs[mutation].mult
	end
	return 1
end

function Formula.cps(state: any, env: LuckEnv?): number
	local total = 0
	local value = Formula.valueMult(state.launcher)
	for _, entry in state.pets do
		local def = Rarities.defs[entry.rarity]
		local active = math.max(0, (entry.count or 1) - (entry.busy or 0))
		if def and active > 0 then
			local dup = 1 + 0.1 * math.min(math.max(active - 1, 0), 20)
			total += def.cps * value * dup * Formula.mutationMult(entry.mutation)
		end
	end
	total *= Formula.coinMultFromPasses(state)
	total *= 1 + Formula.buildingLevel(state, 'mint') * (ExtrasAny.buildings.mint.perLevel) * Formula.buildingBoost(state)
	total *= 1 + Formula.buildingLevel(state, 'well') * (ExtrasAny.buildings.well.perLevel) * Formula.buildingBoost(state)
	total *= 1 + Formula.traitBonus(state, 'coins')
	total *= 1 + Formula.ascensionBonus(state)
	total *= 1 + Formula.evoBonus(state, 'coins')
	total *= 1 + Formula.personaBonus(state, 'coins')
	total *= 1 + Formula.setBonus(state, 'coins')
	total *= 1 + Formula.affinityBonus(state)
	if state.flags and (state.flags.paradeUntil or 0) > os.time() then
		total *= ExtrasAny.bonus.parade.coinMult
	end
	local e: LuckEnv = env or {}
	total *= e.eventCoins or 1
	total *= e.extraCoins or 1
	return total
end

function Formula.ascensionBonus(state: any): number
	return Extras.ascension.perLevel * (state.ascension or 0)
end

function Formula.buildingLevel(state: any, id: string): number
	local buildings = state.buildings
	if not buildings then
		return 0
	end
	return buildings[id] or 0
end

function Formula.traitBonus(state: any, field: string): number
	local sum = 0
	local defs: any = ExtrasAny.traits.defs
	for _, entry in state.pets do
		local trait = entry.trait
		if trait then
			local def = defs[trait]
			local value = if def then def[field] else nil
			if type(value) == 'number' then
				sum += value
			end
		end
	end
	return math.min(0.5, sum)
end

function Formula.multiLaunches(state: any): number
	return 1 + math.clamp(state.multiLvl or 0, 0, Extras.multiLaunch.maxLevel)
end

function Formula.multiLaunchCost(state: any): number?
	local lvl = state.multiLvl or 0
	if lvl >= Extras.multiLaunch.maxLevel then
		return nil
	end
	return math.floor(Extras.multiLaunch.baseCost * Extras.multiLaunch.costScale ^ lvl)
end

function Formula.offlineCapSeconds(state: any): number
	local lvl = math.clamp(state.offlineLvl or 0, 0, Extras.offline.maxLevel)
	return (Extras.offline.baseHours + Extras.offline.hoursPerLevel * lvl) * 3600
end

function Formula.offlineUpgradeCost(state: any): number?
	local lvl = state.offlineLvl or 0
	if lvl >= Extras.offline.maxLevel then
		return nil
	end
	return math.floor(Extras.offline.baseCost * Extras.offline.costScale ^ lvl)
end

function Formula.buildingCost(id: string, level: number): number?
	local def = ExtrasAny.buildings[id]
	if not def or level >= def.maxLevel then
		return nil
	end
	return math.floor(def.baseCost * def.costScale ^ level)
end

function Formula.seasonIndex(): number
	return math.floor(os.time() / (Extras.season.days * 86400))
end

function Formula.seasonTier(xp: number): number
	return math.clamp(math.floor(xp / Extras.season.xpPerTier), 0, Extras.season.tiers)
end

function Formula.hatUnlocked(state: any, hatId: string): boolean
	local defs: any = ExtrasAny.hats.defs
	local def = defs[hatId]
	if not def then
		return false
	end
	local value = state.stats[def.needStat] or 0
	return value >= def.need
end

function Formula.achievementValue(state: any, stat: string): number
	if stat == 'petsOwned' then
		return Formula.penUsed(state)
	elseif stat == 'discoveries' then
		return Formula.indexCount(state)
	elseif stat == 'gears' then
		return state.gears or 0
	elseif stat == 'ascension' then
		return state.ascension or 0
	end
	return state.stats[stat] or 0
end

function Formula.sellValue(rarity: string, mutation: string?): number
	local def = Rarities.defs[rarity]
	if not def then
		return 0
	end
	return math.floor(def.sell * Formula.mutationMult(mutation))
end

function Formula.gearsForPets(pets: { any }, gearMult: number): number
	local gears = 0
	for _, entry in pets do
		local def = Rarities.defs[entry.rarity]
		if def then
			local mult = if entry.mutation then 2 else 1
			gears += def.gears * mult * entry.count
		end
	end
	return math.floor(gears * gearMult)
end

function Formula.penCapacity(state: any): number
	local penLvl = state.penLvl or 1
	local cap = Launchers.pen.base + Launchers.pen.perLevel * (penLvl - 1)
	if (state.deck or 0) > 0 then
		cap += Extras.deck.penBonus
	end
	cap += (Formula.baseLevel(state) - 1) * ExtrasAny.base.penPerLevel
	return cap
end

function Formula.penUsed(state: any): number
	local total = 0
	for _, entry in state.pets do
		total += math.max(0, (entry.count or 1) - (entry.busy or 0))
	end
	return total
end

function Formula.growOf(entry: any): number
	return entry.grow or 0
end

function Formula.feedCost(rarity: string, grow: number): number?
	local def = Rarities.defs[rarity]
	if not def or grow >= Extras.grow.max then
		return nil
	end
	return math.floor((60 + 50 * def.index) * (grow + 1) * 1.4 ^ grow)
end

function Formula.indexCount(state: any): number
	local count = 0
	for _ in state.index do
		count += 1
	end
	return count
end

function Formula.fuseNextRarity(rarity: string): string?
	local order = Rarities.order
	for index, id in order do
		if id == rarity then
			return order[math.min(#order, index + 1)]
		end
	end
	return nil
end

function Formula.overclockReady(state: any): boolean
	return Formula.launcherLevel(state.launcher) >= 10
end

function Formula.overclockGears(state: any): number
	return Formula.gearsForPets(state.pets, Formula.gearMultFromPasses(state))
end

function Formula.overclockNewLuck(state: any, env: LuckEnv?): number
	local copy = table.clone(state)
	copy.gears = (state.gears or 0) + Formula.overclockGears(state)
	copy.launcher = { tier = state.launcher.tier, luckLvl = 1, speedLvl = 1, valueLvl = 1 }
	copy.pets = {}
	return Formula.luck(copy, env)
end

function Formula.evoBonus(state: any, field: string): number
	local sum = 0
	for _, entry in state.pets or {} do
		sum += (entry.evo or 0) * Extras.evolution.perLevel
	end
	if field ~= 'luck' and field ~= 'coins' then
		return 0
	end
	return math.min(0.6, sum)
end

function Formula.evolutionCost(evo: number): number
	return math.floor(Extras.evolution.baseCost * Extras.evolution.costScale ^ evo)
end

function Formula.personaBonus(state: any, field: string): number
	local sum = 0
	local defs: any = ExtrasAny.personalities.defs
	for _, entry in state.pets or {} do
		local persona = entry.persona
		if persona then
			local def = defs[persona]
			local value = if def then def[field] else nil
			if type(value) == 'number' then
				sum += value
			end
		end
	end
	return math.min(0.5, sum)
end

function Formula.setProgress(state: any, tier: number): number
	local found = 0
	local index = state.index or {}
	for _, pet in Pets.all do
		if pet.tier == tier and index[pet.id] then
			found += 1
		end
	end
	return found
end

function Formula.setBonus(state: any, field: string): number
	local total = 0
	local defs: any = ExtrasAny.sets.defs
	for _, id in ExtrasAny.sets.order do
		local def = defs[id]
		if def and Formula.setProgress(state, def.tier) >= 20 then
			local value = def[field]
			if type(value) == 'number' then
				total += value
			end
		end
	end
	return total
end

function Formula.affinityLevel(points: number): number
	return math.clamp(math.floor((points or 0) / Extras.affinity.pointsPerLevel), 0, Extras.affinity.maxLevel)
end

function Formula.affinityBonus(state: any): number
	local sum = 0
	for _, entry in state.pets or {} do
		sum += Formula.affinityLevel(entry.affinity or 0) * Extras.affinity.coinsPerLevel
	end
	return math.min(0.5, sum)
end

function Formula.comboBonus(state: any): number
	local combo = math.clamp((state.stats and state.stats.combo) or 0, 0, Extras.combo.max)
	return combo * Extras.combo.luckPer
end

function Formula.comboCoinBonus(state: any): number
	local combo = math.clamp((state.stats and state.stats.combo) or 0, 0, Extras.combo.max)
	return combo * Extras.combo.coinsPer
end

function Formula.critChance(state: any): number
	local luck = Formula.luck(state)
	return math.min(Extras.crit.max, Extras.crit.base + luck * Extras.crit.perLuck)
end

function Formula.weatherBonus(id: string?, field: string): number
	for _, def in ExtrasAny.weather.types do
		if def.id == id then
			local value = def[field]
			return if type(value) == 'number' then value else 1
		end
	end
	return 1
end

function Formula.luckBreakdown(state: any, env: LuckEnv?): { any }
	local list: { any } = {}
	local function add(label: string, value: number)
		table.insert(list, { label = label, value = value })
	end
	add('Launcher', Formula.launcherLuck(state.launcher))
	add('Gears', 1 + 0.01 * (state.gears or 0))
	add('Parts', 1 + Formula.partLuckSum(state))
	if Formula.filledPads(state) >= Parts.padCount then
		add('Pad synergy', 1 + Parts.synergy)
	end
	add('Passes', Formula.luckMultFromPasses(state))
	add('Pet growth', 1 + Formula.petGrowBonus(state))
	add('Companion', 1 + Formula.companionBonus(state))
	if state.flags then
		add('Index rewards', 1 + (tonumber(state.flags.indexLuck) or 0))
		add('Guild', 1 + (tonumber(state.flags.guildBonus) or 0))
	end
	add('Luck Shrine', 1 + Formula.buildingLevel(state, 'shrine') * (ExtrasAny.buildings.shrine.perLevel) * Formula.buildingBoost(state))
	add('Base level', Formula.buildingBoost(state))
	add('Traits', 1 + Formula.traitBonus(state, 'luck'))
	add('Ascension', 1 + Formula.ascensionBonus(state))
	add('Evolution', 1 + Formula.evoBonus(state, 'luck'))
	add('Personalities', 1 + Formula.personaBonus(state, 'luck'))
	add('Collections', 1 + Formula.setBonus(state, 'luck'))
	add('Combo', 1 + Formula.comboBonus(state))
	local e: LuckEnv = env or {}
	add('Event and boosts', (e.eventLuck or 1) * (e.extraLuck or 1))
	return list
end

return Formula
