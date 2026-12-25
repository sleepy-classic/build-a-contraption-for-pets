--!strict

export type UpgradeId = 'luck' | 'speed' | 'value'

local Launchers: any = {
	maxLevel = 30,
	tiers = {
		{ id = 1, name = 'Cardboard Coaster', baseLuck = 1, income = 1, cost = 0, color = Color3.fromRGB(196, 148, 92), accent = Color3.fromRGB(255, 214, 150) },
		{ id = 2, name = 'Toy Tower', baseLuck = 2.5, income = 2, cost = 2500, color = Color3.fromRGB(255, 110, 190), accent = Color3.fromRGB(120, 230, 255) },
		{ id = 3, name = 'Neon Arcade', baseLuck = 6, income = 4, cost = 15000, color = Color3.fromRGB(255, 79, 216), accent = Color3.fromRGB(33, 184, 255) },
		{ id = 4, name = 'Lab Reactor', baseLuck = 15, income = 8, cost = 75000, color = Color3.fromRGB(90, 200, 170), accent = Color3.fromRGB(120, 255, 150) },
		{ id = 5, name = 'Cosmic Loop', baseLuck = 40, income = 16, cost = 300000, color = Color3.fromRGB(38, 70, 200), accent = Color3.fromRGB(255, 197, 61) },
	},
	upgrade = {
		luck = { base = 120, perLevel = 0.15 },
		speed = { base = 90, factor = 0.93, floor = 0.6 },
		value = { base = 100, perLevel = 0.12 },
	},
	costScale = 2.05,
	baseCooldown = 6,
	visualStages = { 5, 10, 15, 20, 25 },
	pen = { base = 40, perLevel = 10, maxLevel = 10, cost = 400, costScale = 2.4 },
}

return table.freeze(Launchers)
