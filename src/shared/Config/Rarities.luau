--!strict
export type RarityId = 'Common' | 'Uncommon' | 'Rare' | 'Epic' | 'Legendary' | 'Mythic' | 'Secret'

export type RarityDef = {
	index: number,
	weight: number,
	cps: number,
	gears: number,
	sell: number,
	color: Color3,
	glow: Color3,
}

local order: { RarityId } = { 'Common', 'Uncommon', 'Rare', 'Epic', 'Legendary', 'Mythic', 'Secret' }

local defs: { [string]: RarityDef } = {
	Common = { index = 1, weight = 600, cps = 1, gears = 1, sell = 50, color = Color3.fromRGB(184, 196, 208), glow = Color3.fromRGB(226, 234, 242) },
	Uncommon = { index = 2, weight = 280, cps = 3, gears = 1, sell = 120, color = Color3.fromRGB(58, 208, 122), glow = Color3.fromRGB(120, 240, 170) },
	Rare = { index = 3, weight = 86, cps = 10, gears = 2, sell = 400, color = Color3.fromRGB(33, 184, 255), glow = Color3.fromRGB(130, 220, 255) },
	Epic = { index = 4, weight = 28, cps = 40, gears = 5, sell = 1500, color = Color3.fromRGB(155, 92, 255), glow = Color3.fromRGB(200, 150, 255) },
	Legendary = { index = 5, weight = 5.2, cps = 150, gears = 12, sell = 6000, color = Color3.fromRGB(255, 165, 31), glow = Color3.fromRGB(255, 210, 120) },
	Mythic = { index = 6, weight = 0.72, cps = 700, gears = 40, sell = 25000, color = Color3.fromRGB(255, 77, 94), glow = Color3.fromRGB(255, 140, 150) },
	Secret = { index = 7, weight = 0.08, cps = 5000, gears = 150, sell = 100000, color = Color3.fromRGB(255, 107, 214), glow = Color3.fromRGB(255, 255, 255) },
}

return table.freeze({ order = table.freeze(order), defs = table.freeze(defs) })
