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
}
