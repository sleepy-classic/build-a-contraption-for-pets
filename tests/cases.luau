local Formula = __M['Formula']
local Format = __M['Format']
local Pets = __CONFIG.Pets
local Rarities = __CONFIG.Rarities
local Launchers = __CONFIG.Launchers
local Parts = __CONFIG.Parts
local Mutations = __CONFIG.Mutations
local Shop = __CONFIG.Shop
local Live = __CONFIG.Live

local failures = 0
local function check(name, cond, detail)
	if cond then
		print('PASS ' .. name)
	else
		failures += 1
		print('FAIL ' .. name .. (detail and (' :: ' .. tostring(detail)) or ''))
	end
end

check('100 pets', #Pets.all == 100, #Pets.all)
local ids = {}
local dupId = false
for _, pet in Pets.all do
	if ids[pet.id] then dupId = true end
	ids[pet.id] = true
end
check('pet ids unique', not dupId)
local tierRarity = {}
for _, pet in Pets.all do
	tierRarity[pet.tier] = tierRarity[pet.tier] or {}
	tierRarity[pet.tier][pet.rarity] = true
end
local allTiersCovered = true
for tier = 1, 5 do
	for _, rarity in Rarities.order do
		if not (tierRarity[tier] and tierRarity[tier][rarity]) then allTiersCovered = false end
	end
end
check('every tier has every rarity', allTiersCovered)

local weightSum = 0
for _, rarity in Rarities.order do weightSum += Rarities.defs[rarity].weight end
check('weights sum to 1000', math.abs(weightSum - 1000) < 0.001, weightSum)

local seed = 12345
local function rng(): number
	seed = (seed * 16807) % 2147483647
	return (seed - 1) / 2147483646
end

local odds1 = Formula.odds(1, false)
local sum1 = 0
for _, rarity in Rarities.order do sum1 += odds1[rarity] end
check('odds sum to 1', math.abs(sum1 - 1) < 1e-6, sum1)

local function simulate(luck, n, forced)
	local counts = {}
	for _ = 1, n do
		local r = Formula.rollRarity(luck, forced or false, rng)
		counts[r] = (counts[r] or 0) + 1
	end
	return counts
end

local c1 = simulate(1, 20000)
local c10 = simulate(10, 20000)
local function epicPlus(counts)
	local total = 0
	for rarity, n in counts do
		if Rarities.defs[rarity].index >= 4 then total += n end
	end
	return total
end
local e1 = epicPlus(c1)
local e10 = epicPlus(c10)
check('luck 10 gives more Epic+ than luck 1', e10 > e1 * 2, tostring(e1) .. ' vs ' .. tostring(e10))

local forcedCounts = simulate(5, 500, true)
local forcedOk = true
for rarity in forcedCounts do
	if Rarities.defs[rarity].index < 4 then forcedOk = false end
end
check('forced pity only rolls Epic+', forcedOk)

local forcedOdds = Formula.odds(1, true)
check('forced odds hide Common', forcedOdds.Common == 0)

check('upgrade luck cost lvl1', Formula.upgradeCost('luck', 1) == 120, Formula.upgradeCost('luck', 1))
check('upgrade luck cost lvl2', Formula.upgradeCost('luck', 2) == math.floor(120 * 2.05), Formula.upgradeCost('luck', 2))
check('upgrade max level nil', Formula.upgradeCost('luck', 30) == nil)
check('speed cooldown lvl1', math.abs(Formula.cooldown({ speedLvl = 1 }) - 6) < 1e-6)
check('speed cooldown lvl2', math.abs(Formula.cooldown({ speedLvl = 2 }) - 6 * 0.93) < 1e-6)
check('speed cooldown at max level', math.abs(Formula.cooldown({ speedLvl = 30 }) - math.max(0.6, 6 * 0.93 ^ 29)) < 1e-6, Formula.cooldown({ speedLvl = 30 }))
check('part cost lvl1', Formula.partCost('fan', 1) == 180, Formula.partCost('fan', 1))
check('part cost lvl2', Formula.partCost('fan', 2) == math.floor(180 * 1.9), Formula.partCost('fan', 2))
check('part max level nil', Formula.partCost('fan', 11) == nil)

local state = {
	launcher = { tier = 1, luckLvl = 1, speedLvl = 1, valueLvl = 1 },
	gears = 0,
	parts = { { id = 'domino', pad = 1, level = 1 }, { id = 'trampoline', pad = 2, level = 1 } },
	pets = {},
	passes = {},
	penLvl = 1,
	boosts = {},
	flags = {},
	stats = {},
}
local luckBase = Formula.luck(state, {})
check('starter luck from parts', math.abs(luckBase - 1.05) < 1e-6, luckBase)
state.parts = {}
for pad = 1, 8 do
	state.parts[pad] = { id = 'domino', pad = pad, level = 1 }
end
local luckFull = Formula.luck(state, {})
check('full pads synergy +25%', math.abs(luckFull - 1.16 * 1.25) < 1e-6, luckFull)

state.passes = { luckx2 = true, starter = true }
check('pass luck multiplies', math.abs(Formula.luck(state, {}) - luckFull * 2 * 1.25) < 1e-6)
state.passes = {}
state.gears = 100
check('gears add +1% luck each', math.abs(Formula.luck(state, {}) - luckFull * 2) < 1e-6)
state.gears = 0
check('luck capped at 1000', Formula.luck({ launcher = { tier = 5, luckLvl = 30, speedLvl = 1, valueLvl = 1 }, gears = 100000, parts = {}, passes = {}, pets = {} }, {}) == 1000)

state.pets = { { petId = '1_01', rarity = 'Common', mutation = nil, count = 1 } }
check('common pet cps = 1', math.abs(Formula.cps(state, {}) - 1) < 1e-6, Formula.cps(state, {}))
state.pets = { { petId = '1_01', rarity = 'Common', mutation = 'Golden', count = 3 } }
check('dup and mutation cps', math.abs(Formula.cps(state, {}) - (1 + 0.1 * 2) * 2) < 1e-6, Formula.cps(state, {}))

local gears = Formula.gearsForPets({ { rarity = 'Common', count = 2 }, { rarity = 'Epic', mutation = 'Lava', count = 1 } }, 2)
check('overclock gears', gears == math.floor((1 * 2 + 5 * 2) * 2), gears)

check('pen capacity lvl1', Formula.penCapacity({ penLvl = 1 }) == 40)
check('pen capacity lvl10', Formula.penCapacity({ penLvl = 10 }) == 130)

local mutationCount = 0
for _ = 1, 20000 do
	if Formula.rollMutation(rng) ~= nil then mutationCount += 1 end
end
local rate = mutationCount / 20000
check('mutation rate near 4%', rate > 0.03 and rate < 0.05, rate)

check('passes never sell random pets', (function()
	for _, pass in Shop.passes do
		if pass.pet or pass.capsule or pass.box then return false end
	end
	return true
end)())

check('number formatting', Format.num(1234567) == '1.23M', Format.num(1234567))
check('percent formatting', Format.percent(0.06) == '6.0%', Format.percent(0.06))

local rolled = Formula.pickPet('Secret', { [1] = true }, rng)
check('secret roll respects unlocked tiers', rolled.tier == 1, rolled.tier)

check('all part ids resolve', (function()
	for _, id in Parts.order do
		if not Formula.partCost(id, 1) then return false end
	end
	return #Parts.order == 11
end)())

check('quests table has 10 quests', #Live.quests == 10, #Live.quests)
check('daily has 7 days', #Live.daily == 7)

local Extras = __CONFIG.Extras
check('penUsed sums counts', Formula.penUsed({ pets = { { count = 3 }, { count = 2 } } }) == 5)
check('penUsed empty', Formula.penUsed({ pets = {} }) == 0)
check('feedCost scales', (Formula.feedCost('Rare', 1) or 0) > (Formula.feedCost('Rare', 0) or 0))
check('feedCost nil at max', Formula.feedCost('Rare', Extras.grow.max) == nil)
check('fuse Mythic to Secret', Formula.fuseNextRarity('Mythic') == 'Secret')
check('fuse Secret stays Secret', Formula.fuseNextRarity('Secret') == 'Secret')
check('companion bonus none', Formula.companionBonus({ pets = {}, flags = {} }) == 0)
check('companion bonus equipped', Formula.companionBonus({ pets = { { petId = 'p', rarity = 'Rare', mutation = nil } }, flags = { companion = { petId = 'p', mutation = '' } } }) > 0)
check('index count', Formula.indexCount({ index = { a = 1, b = 2, c = 3 } }) == 3)
check('grow luck bonus', Formula.petGrowBonus({ pets = { { grow = 4 } } }) > 0)
check('multi launches base', Formula.multiLaunches({ multiLvl = 0 }) == 1)
check('multi launches max 3', Formula.multiLaunches({ multiLvl = 5 }) == 3)
check('offline cap base hours', Formula.offlineCapSeconds({ offlineLvl = 0 }) == 4 * 3600)
check('offline cap scales', Formula.offlineCapSeconds({ offlineLvl = 3 }) == 10 * 3600)
check('season tier', Formula.seasonTier(Extras.season.xpPerTier * 2 + 1) == 2)
check('hat locked at start', Formula.hatUnlocked({ stats = { petsCaught = 0 } }, 'top') == false)
check('hat unlock at 40', Formula.hatUnlocked({ stats = { petsCaught = 40 } }, 'top') == true)
check('building cost nil at max', Formula.buildingCost('shrine', 10) == nil)
check('building cost scales', (Formula.buildingCost('mint', 1) or 0) > (Formula.buildingCost('mint', 0) or 0))
check('trait bonus from greedy', Formula.traitBonus({ pets = { { trait = 'greedy' } } }, 'coins') > 0)
check('ascension bonus', math.abs(Formula.ascensionBonus({ ascension = 2 }) - 0.2) < 1e-6)
check('boost items valid', (function()
	if #Extras.boosts.items < 3 then return false end
	for _, item in Extras.boosts.items do
		if type(item.cost) ~= 'number' or type(item.kind) ~= 'string' then return false end
	end
	return true
end)())
check('theme skins exist in shop order', (function()
	for _, id in Extras.themes.order do
		if not Extras.themes.defs[id] then return false end
		if not table.find(Shop.skinOrder, id) then return false end
	end
	return true
end)())
check('treasure bounds', Extras.treasure.minCoins < Extras.treasure.maxCoins and Extras.treasure.life > 0)
check('every mutation has def', (function()
	for _, id in Mutations.order do
		if not Mutations.defs[id] then return false end
	end
	return true
end)())
check('evolution cost scales', Formula.evolutionCost(1) > Formula.evolutionCost(0))
check('evo bonus from evolved pets', Formula.evoBonus({ pets = { { evo = 1 } } }, 'coins') > 0)
check('persona bonus playful coins', Formula.personaBonus({ pets = { { persona = 'playful' } } }, 'coins') > 0)
check('set progress counts discovered', Formula.setProgress({ index = { ['1_01'] = { count = 1 } } }, 1) == 1)
check('set bonus zero when incomplete', Formula.setBonus({ index = { ['1_01'] = { count = 1 } } }, 'coins') == 0)
check('affinity level', Formula.affinityLevel(8) == 2)
check('affinity bonus from pets', Formula.affinityBonus({ pets = { { affinity = 8 } } }) > 0)
check('combo bonus scales', Formula.comboBonus({ stats = { combo = 5 } }) > Formula.comboBonus({ stats = { combo = 1 } }))
check('crit chance in range', (function()
	local c = Formula.critChance({ launcher = { tier = 1, luckLvl = 1, speedLvl = 1, valueLvl = 1 }, gears = 0, parts = {}, pets = {}, passes = {}, flags = {} })
	return c > 0 and c <= Extras.crit.max
end)())
check('weather bonus lookup', Formula.weatherBonus('rainbow', 'luck') > 1 and Formula.weatherBonus('nope', 'luck') == 1)
check('luck breakdown lists sources', #Formula.luckBreakdown({ launcher = { tier = 1, luckLvl = 1, speedLvl = 1, valueLvl = 1 }, gears = 0, parts = {}, pets = {}, passes = {}, flags = {} }, {}) > 5)
check('deck raises pen capacity', Formula.penCapacity({ penLvl = 1, deck = 1 }) == 80)
check('extras new feature tables', (function()
	return #Extras.weather.types >= 4 and #Extras.contracts.defs >= 5 and #Extras.personalities.order >= 4 and #Extras.sets.order == 5
end)())
check('base level defaults to 1', Formula.baseLevel({}) == 1)
check('base upgrade cost scales', (Formula.baseUpgradeCost({ baseLevel = 2 }) or 0) > (Formula.baseUpgradeCost({ baseLevel = 1 }) or 0))
check('base upgrade max nil', Formula.baseUpgradeCost({ baseLevel = Extras.base.maxLevel }) == nil)
check('base title defined', type(Formula.baseTitle({ baseLevel = 3 })) == 'string')
check('base pen capacity bonus', Formula.penCapacity({ penLvl = 1, baseLevel = 2 }) == 48)
check('base decor slots grow', Formula.decorSlots({ baseLevel = 3 }) == 4)
check('base decor slots reach max', Formula.decorSlots({ baseLevel = 10 }) == Extras.decor.maxSlots)
check('base building boost grows', Formula.buildingBoost({ baseLevel = 5 }) > Formula.buildingBoost({ baseLevel = 1 }))
check('mutation chance boosted by meteor', Formula.mutationChance({ flags = { meteorUntil = os.time() + 10 }, boosts = {}, pets = {} }) > Formula.mutationChance({ flags = {}, boosts = {}, pets = {} }))
check('mutations expanded', #Mutations.order == 12, #Mutations.order)
check('wishing well building', Extras.buildings.well ~= nil and table.find(Extras.buildingsOrder, 'well') ~= nil)
check('new decor items', #Extras.decor.items == 11, #Extras.decor.items)
check('decor slot positions cover max slots', #Extras.decor.slotPositions >= Extras.decor.maxSlots)
check('hats expanded', #Extras.hats.order == 12, #Extras.hats.order)
check('traits expanded', #Extras.traits.order == 9, #Extras.traits.order)
check('bonus table complete', Extras.bonus.dailyChest ~= nil and Extras.bonus.parade ~= nil and Extras.bonus.well ~= nil and Extras.bonus.autoFeed ~= nil)
check('weather expanded', #Extras.weather.types == 9, #Extras.weather.types)
check('parade boosts luck', (function()
	local parade = { launcher = { tier = 1, luckLvl = 1, speedLvl = 1, valueLvl = 1 }, gears = 0, parts = {}, pets = {}, passes = {}, flags = { paradeUntil = os.time() + 30 }, boosts = {} }
	local plain = { launcher = { tier = 1, luckLvl = 1, speedLvl = 1, valueLvl = 1 }, gears = 0, parts = {}, pets = {}, passes = {}, flags = {}, boosts = {} }
	return Formula.luck(parade, {}) > Formula.luck(plain, {})
end)())
check('new codes exist', (function()
	for _, code in { 'BASEUP', 'PETCAFE', 'LUCKYCAT', 'FEATURES' } do
		if Shop.codes[code] == nil then
			return false
		end
	end
	return true
end)())
check('every personality has an ability', (function()
	if Extras.abilities.cooldown <= 0 then
		return false
	end
	for _, id in Extras.personalities.order do
		local def = Extras.abilities.defs[id]
		if not def or type(def.name) ~= 'string' or type(def.kind) ~= 'string' then
			return false
		end
	end
	return true
end)())
check('expedition missions valid', (function()
	local list = Extras.expeditions and Extras.expeditions.missions
	if type(list) ~= 'table' or #list < 4 then
		return false
	end
	for _, def in list do
		if type(def.id) ~= 'string' or type(def.name) ~= 'string' then
			return false
		end
		if type(def.minutes) ~= 'number' or def.minutes < 5 or def.minutes > 60 then
			return false
		end
	end
	return Extras.expeditions.maxSlots >= 1
end)())
check('busy pets leave the pen', Formula.penUsed({ pets = { { count = 3, busy = 1 }, { count = 2, busy = 2 } } }) == 2)
check('busy pets skip cps', (function()
	local s = {
		launcher = { tier = 1, luckLvl = 1, speedLvl = 1, valueLvl = 1 },
		gears = 0,
		parts = {},
		passes = {},
		flags = {},
		boosts = {},
		pets = { { petId = '1_01', rarity = 'Common', mutation = nil, count = 1, busy = 1 } },
	}
	return Formula.cps(s, {}) == 0
end)())

if failures > 0 then
	error('TESTS FAILED: ' .. tostring(failures))
end
print('ALL TESTS PASSED')
