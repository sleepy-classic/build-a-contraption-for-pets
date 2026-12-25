--!strict

local Live: any = {
	eventInterval = 480,
	eventDuration = 60,
	events = {
		{ id = 'rainbow', name = 'Rainbow Roll', luckMult = 2, desc = '2x Luck for everyone', sky = 'rainbow' },
		{ id = 'golden', name = 'Golden Hour', coinsMult = 3, desc = '3x Coins for everyone', sky = 'golden' },
		{ id = 'storm', name = 'Ball Storm', stormEvery = 5, desc = 'Every 5th launch drops a free extra pet', sky = 'storm' },
		{ id = 'fog', name = 'Lucky Fog', pityMult = 2, desc = 'Pity timer fills twice as fast', sky = 'fog' },
	},
	daily = {
		{ day = 1, coins = 1000, label = '1,000 Coins' },
		{ day = 2, part = 'fan', label = 'A free Fan' },
		{ day = 3, coins = 5000, label = '5,000 Coins' },
		{ day = 4, pet = 'random', label = 'A random pet' },
		{ day = 5, luckBoost = 1800, label = '30m 2x Luck' },
		{ day = 6, coins = 25000, label = '25,000 Coins' },
		{ day = 7, pet = 'rare', coinsBoost = 3600, label = 'Rare+ pet and 1h 2x Coins' },
	},
	playtime = {
		{ minutes = 5, coins = 500, label = '500 Coins' },
		{ minutes = 15, coins = 2000, label = '2,000 Coins' },
		{ minutes = 30, luckyBalls = 1, label = '1 Lucky Ball' },
		{ minutes = 45, coins = 10000, label = '10,000 Coins' },
		{ minutes = 60, luckBoost = 1800, label = '30m 2x Luck' },
	},
	quests = {
		{ id = 'launch', name = 'Launch 20 times', stat = 'launches', goal = 20, coins = 1500 },
		{ id = 'rareCatch', name = 'Catch 3 Rare or better', stat = 'rarePlus', goal = 3, coins = 2000 },
		{ id = 'upgrades', name = 'Buy 5 upgrades', stat = 'upgrades', goal = 5, coins = 1200 },
		{ id = 'placePart', name = 'Place a part', stat = 'partsPlaced', goal = 1, coins = 800 },
		{ id = 'mutated', name = 'Catch a mutated pet', stat = 'mutated', goal = 1, coins = 2500 },
		{ id = 'eventLaunch', name = 'Launch during a Sky Event', stat = 'eventLaunches', goal = 5, coins = 1800 },
		{ id = 'visitBase', name = 'Visit another base', stat = 'visits', goal = 1, coins = 1000 },
		{ id = 'epicCatch', name = 'Catch an Epic or better', stat = 'epicPlus', goal = 1, coins = 4000 },
		{ id = 'feedPet', name = 'Feed 5 pets', stat = 'feeds', goal = 5, coins = 1500 },
		{ id = 'tradeOnce', name = 'Complete a trade', stat = 'trades', goal = 1, coins = 2000 },
	},
	questAllBonus = { coins = 5000, luckyBalls = 1 },
	luckyBall = { interval = 600, baseCap = 3 },
	groupId = 0,
	bonuses = { friend = 0.05, friendMax = 0.25, group = 0.10, premium = 0.20 },
	pityThreshold = 40,
	pityLuckyMult = 5,
}

local eventById = {}
for _, e in Live.events do
	eventById[e.id] = e
end
local questById = {}
for _, q in Live.quests do
	questById[q.id] = q
end
Live.eventById = eventById
Live.questById = questById

return table.freeze(Live)
