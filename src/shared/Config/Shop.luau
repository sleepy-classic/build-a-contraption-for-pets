--!strict

local passes: { any } = {
	{ id = 'starter', name = 'Starter Spark', price = 49, gamePassId = 0, luckMult = 1.25, desc = '+25% Luck forever.' },
	{ id = 'gearx2', name = 'Gear Doubler', price = 99, gamePassId = 0, gearMult = 2, desc = 'Overclock pays double Gears.' },
	{ id = 'luckyball', name = 'Lucky Ball+', price = 99, gamePassId = 0, luckyCap = 5, luckyRate = 2, desc = 'Hold 5 lucky balls. Charges twice as fast.' },
	{ id = 'coinx2', name = '2x Coins', price = 149, gamePassId = 0, coinMult = 2, desc = 'Every pet pays double.' },
	{ id = 'luckx2', name = '2x Luck', price = 199, gamePassId = 0, luckMult = 2, desc = 'Double Luck on every launch.' },
	{ id = 'autolaunch', name = 'Auto Launch', price = 299, gamePassId = 0, auto = true, desc = 'Launches by itself the moment it is ready.' },
	{ id = 'skin_neon', name = 'Neon Night Island', price = 99, gamePassId = 0, skin = 'Neon', desc = 'Deck, sky and lights go pink and cyan.' },
	{ id = 'skin_aurora', name = 'Aurora Island', price = 149, gamePassId = 0, skin = 'Aurora', desc = 'A green ribbon sky over your workshop.' },
	{ id = 'vip', name = 'VIP', price = 1999, gamePassId = 0, luckMult = 1.5, coinMult = 2, skin = 'Gold', desc = '+50% Luck, 2x Coins and the gold deck.' },
	{ id = 'eternal', name = 'Eternal Loop', price = 3999, gamePassId = 0, luckMult = 2, coinMult = 2, gearMult = 2, skin = 'Aurora', desc = '2x Luck, 2x Coins and 2x Gears.' },
}

local products: { any } = {
	{ id = 'coins_small', name = '1,000 Coins', price = 49, productId = 0, kind = 'coins', coins = 1000, desc = 'A small boost for the next upgrade.' },
	{ id = 'coins_med', name = '6,000 Coins', price = 199, productId = 0, kind = 'coins', coins = 6000, desc = 'Enough for a few launcher levels.' },
	{ id = 'coins_big', name = '30,000 Coins', price = 799, productId = 0, kind = 'coins', coins = 30000, desc = 'Skip a whole evening of grinding.' },
	{ id = 'ticket', name = 'Event Ticket', price = 149, productId = 0, kind = 'personalGolden', minutes = 5, desc = 'Starts a personal Golden Hour for 5 minutes.' },
	{ id = 'boost_luck', name = '30m 2x Luck', price = 99, productId = 0, kind = 'boostLuck', minutes = 30, desc = 'Double Luck for 30 minutes.' },
	{ id = 'boost_coins', name = '1h 2x Coins', price = 149, productId = 0, kind = 'boostCoins', minutes = 60, desc = 'Double coins for an hour.' },
	{ id = 'bundle_starter', name = 'Starter Bundle', price = 499, productId = 0, kind = 'bundleStarter', desc = '5,000 coins, 30m 2x Luck and 2 Lucky Balls.' },
	{ id = 'bundle_sky', name = 'Sky Bundle', price = 999, productId = 0, kind = 'bundleSky', desc = '20,000 coins, 1h 2x Coins, Event Ticket and 3 Lucky Balls.' },
}

local codes: { [string]: any } = {
	LAUNCH = { coins = 500 },
	FIRST50K = { coins = 2500 },
	CHAIN = { coins = 1200, luckyBalls = 1 },
	SKYHARBOR = { coins = 8000, gears = 2 },
	GOLDENPET = { coins = 3000, luckyBalls = 1 },
	THANKYOU = { coins = 5000 },
	BASEUP = { coins = 10000, gears = 2 },
	PETCAFE = { coins = 3500, luckyBalls = 1 },
	LUCKYCAT = { coins = 4500 },
	FEATURES = { coins = 7500, luckyBalls = 1 },
}

local passById: { [string]: any } = {}
for _, pass in passes do
	passById[pass.id] = pass
end
local productById: { [string]: any } = {}
for _, product in products do
	productById[product.id] = product
end

return table.freeze({
	passes = table.freeze(passes),
	passById = table.freeze(passById),
	products = table.freeze(products),
	productById = table.freeze(productById),
	codes = table.freeze(codes),
	skinOrder = table.freeze({ 'Day', 'Sunset', 'Neon', 'Aurora', 'Gold' }),
})
