--!strict

export type IndexReward = { need: number, coins: number?, gears: number?, luck: number? }

local indexRewards: { IndexReward } = {
	{ need = 10, coins = 1500 },
	{ need = 25, coins = 6000, gears = 2 },
	{ need = 50, coins = 25000, gears = 5, luck = 0.05 },
	{ need = 75, coins = 80000, gears = 10 },
	{ need = 100, coins = 250000, gears = 25, luck = 0.1 },
}

return {
	indexRewards = indexRewards,
	companion = {
		perRarity = 0.008,
		mutation = 0.01,
	},
	grow = {
		max = 10,
		sizePerLevel = 0.05,
		luckPerLevel = 0.003,
	},
	fuse = {
		mutationChance = 10,
	},
	trade = {
		timeout = 90,
	},
	market = {
		fee = 0.05,
		hours = 24,
		maxListings = 60,
		maxPerPlayer = 4,
	},
	offline = {
		baseHours = 4,
		hoursPerLevel = 2,
		maxLevel = 3,
		baseCost = 4000,
		costScale = 4,
		minSeconds = 90,
		rate = 0.5,
	},
	wheel = {
		prizes = {
			{ kind = 'coins', amount = 400, weight = 30 },
			{ kind = 'coins', amount = 1800, weight = 24 },
			{ kind = 'coins', amount = 7500, weight = 12 },
			{ kind = 'gears', amount = 1, weight = 14 },
			{ kind = 'pet', rarity = 'Rare', weight = 8 },
			{ kind = 'luck', seconds = 900, weight = 8 },
			{ kind = 'lucky', weight = 4 },
		},
	},
	multiLaunch = {
		maxLevel = 2,
		baseCost = 3000,
		costScale = 5,
	},
	buildings = {
		feeder = { name = 'Auto Feeder', baseCost = 2500, costScale = 2.2, maxLevel = 5, interval = 40 },
		mint = { name = 'Coin Mint', baseCost = 1800, costScale = 2.4, maxLevel = 10, perLevel = 0.05 },
		shrine = { name = 'Luck Shrine', baseCost = 3000, costScale = 2.5, maxLevel = 10, perLevel = 0.03 },
	},
	buildingsOrder = { 'feeder', 'mint', 'shrine' },
	decor = {
		slots = 3,
		slotPositions = { Vector3.new(-46, 0, 8), Vector3.new(44, 0, 8), Vector3.new(-6, 0, -9) },
		items = {
			{ id = 'banner', name = 'Festival Banners', cost = 4000 },
			{ id = 'fountain', name = 'Luck Fountain', cost = 12000 },
			{ id = 'statue', name = 'Golden Statue', cost = 30000 },
			{ id = 'playground', name = 'Pet Playground', cost = 75000 },
			{ id = 'arch', name = 'Neon Arch', cost = 150000 },
		},
	},
	traits = {
		chance = 0.35,
		defs = {
			lucky = { name = 'Lucky', color = Color3.fromRGB(72, 230, 150), luck = 0.05 },
			greedy = { name = 'Greedy', color = Color3.fromRGB(255, 208, 70), coins = 0.10 },
			swift = { name = 'Swift', color = Color3.fromRGB(64, 224, 255), cooldown = 0.05 },
			sparkly = { name = 'Sparkly', color = Color3.fromRGB(255, 92, 200), mutation = 0.01 },
		},
		order = { 'lucky', 'greedy', 'swift', 'sparkly' },
		rerollCost = 2000,
	},
	hats = {
		order = { 'top', 'crown', 'wizard', 'halo' },
		defs = {
			top = { name = 'Top Hat', needStat = 'petsCaught', need = 40 },
			crown = { name = 'Crown', needStat = 'bestRarity', need = 6 },
			wizard = { name = 'Wizard Hat', needStat = 'fusions', need = 8 },
			halo = { name = 'Halo', needStat = 'petsCaught', need = 400 },
		},
	},
	achievements = {
		{ id = 'launch10', name = 'First Rolls', stat = 'launches', goal = 10, coins = 500 },
		{ id = 'launch100', name = 'Launch Addict', stat = 'launches', goal = 100, coins = 4000, gears = 1 },
		{ id = 'launch1000', name = 'Machine Master', stat = 'launches', goal = 1000, coins = 40000, gears = 8 },
		{ id = 'caught50', name = 'Pet Collector', stat = 'petsCaught', goal = 50, coins = 1000 },
		{ id = 'caught500', name = 'Zookeeper', stat = 'petsCaught', goal = 500, coins = 20000, gears = 4 },
		{ id = 'owned25', name = 'Full House', stat = 'petsOwned', goal = 25, coins = 1500 },
		{ id = 'owned100', name = 'Crowded Base', stat = 'petsOwned', goal = 100, coins = 30000, gears = 5 },
		{ id = 'rare25', name = 'Rare Hunter', stat = 'rarePlus', goal = 25, coins = 1200 },
		{ id = 'epic10', name = 'Epic Finds', stat = 'epicPlus', goal = 10, coins = 2500, gears = 1 },
		{ id = 'mutated10', name = 'Shiny Luck', stat = 'mutated', goal = 10, coins = 5000, gears = 2 },
		{ id = 'disc25', name = 'Index Starter', stat = 'discoveries', goal = 25, coins = 1500 },
		{ id = 'disc50', name = 'Index Fan', stat = 'discoveries', goal = 50, coins = 6000, gears = 3 },
		{ id = 'disc100', name = 'Complete Index', stat = 'discoveries', goal = 100, coins = 150000, gears = 20 },
		{ id = 'trades5', name = 'Dealmaker', stat = 'trades', goal = 5, coins = 5000 },
		{ id = 'trades25', name = 'Trade Tycoon', stat = 'trades', goal = 25, coins = 30000, gears = 3 },
		{ id = 'market5', name = 'Market Seller', stat = 'marketSales', goal = 5, coins = 5000 },
		{ id = 'market25', name = 'Shop Owner', stat = 'marketSales', goal = 25, coins = 30000, gears = 3 },
		{ id = 'fuse5', name = 'Alchemist', stat = 'fusions', goal = 5, coins = 3000 },
		{ id = 'fuse25', name = 'Fusion Master', stat = 'fusions', goal = 25, coins = 25000, gears = 3 },
		{ id = 'feed25', name = 'Pet Chef', stat = 'feeds', goal = 25, coins = 2500 },
		{ id = 'feed200', name = 'Feast Time', stat = 'feeds', goal = 200, coins = 20000, gears = 2 },
		{ id = 'gears50', name = 'Gear Hoarder', stat = 'gears', goal = 50, coins = 10000 },
		{ id = 'gears500', name = 'Gear Machine', stat = 'gears', goal = 500, coins = 60000, gears = 5 },
		{ id = 'visits10', name = 'Social Butterfly', stat = 'visits', goal = 10, coins = 1200 },
		{ id = 'wheel10', name = 'Lucky Spinner', stat = 'wheelSpins', goal = 10, coins = 6000 },
		{ id = 'wild5', name = 'Wild Catcher', stat = 'wildCaught', goal = 5, coins = 8000, gears = 2 },
		{ id = 'overclock3', name = 'Overclocker', stat = 'overclocks', goal = 3, coins = 8000, gears = 2 },
		{ id = 'ascend1', name = 'Ascended', stat = 'ascension', goal = 1, coins = 50000, gears = 10 },
	},
	season = {
		days = 14,
		xpPerTier = 150,
		tiers = 30,
		premiumCost = 75000,
		xp = { launch = 12, quest = 60, trade = 120, market = 80, wheel = 40, wild = 90 },
	},
	ascension = {
		perLevel = 0.10,
	},
	guild = {
		maxMembers = 10,
		bankPerLevel = 40000,
		luckPerLevel = 0.01,
		maxLevel = 20,
		codeLength = 5,
	},
	wild = {
		interval = 200,
		life = 70,
		radius = 30,
		heights = 0.05,
	},
	boosts = {
		items = {
			{ id = 'coins', name = 'Coin Surge', desc = 'x2 coins for 15 minutes', cost = 6000, seconds = 900, kind = 'coins' },
			{ id = 'luck', name = 'Luck Charm', desc = 'x2 luck for 15 minutes', cost = 9000, seconds = 900, kind = 'luck' },
			{ id = 'golden', name = 'Golden Hour', desc = 'x3 coins for 5 minutes', cost = 15000, seconds = 300, kind = 'golden' },
			{ id = 'luckyball', name = 'Lucky Ball', desc = 'Fills one Lucky Ball for your next launch', cost = 5000, kind = 'luckyball' },
		},
	},
	themes = {
		order = { 'Sunset', 'Neon', 'Aurora', 'Gold' },
		defs = {
			Sunset = { name = 'Sunset Base', cost = 8000 },
			Neon = { name = 'Neon Base', cost = 30000 },
			Aurora = { name = 'Aurora Base', cost = 75000 },
			Gold = { name = 'Gold Base', cost = 200000 },
		},
	},
	treasure = {
		interval = 150,
		life = 60,
		minCoins = 800,
		maxCoins = 6000,
		gearChance = 0.25,
		bigGearChance = 0.05,
		luckyChance = 0.1,
	},
}
