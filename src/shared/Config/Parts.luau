--!strict

export type PartDef = {
	id: string,
	name: string,
	cost: number,
	luck: number,
	hop: number,
	desc: string,
	color: Color3,
	color2: Color3,
}

local list: { PartDef } = {
	{ id = 'domino', name = 'Domino Run', cost = 150, luck = 0.020, hop = 0.5, desc = 'Sixty little clacks that start it all.', color = Color3.fromRGB(214, 164, 96), color2 = Color3.fromRGB(245, 226, 190) },
	{ id = 'fan', name = 'Fan', cost = 180, luck = 0.025, hop = 3.2, desc = 'A desk fan with a big opinion.', color = Color3.fromRGB(120, 200, 255), color2 = Color3.fromRGB(240, 248, 255) },
	{ id = 'trampoline', name = 'Trampoline', cost = 220, luck = 0.030, hop = 6.5, desc = 'Boing. The ball goes way up.', color = Color3.fromRGB(255, 90, 110), color2 = Color3.fromRGB(255, 220, 140) },
	{ id = 'clover', name = 'Clover Spinner', cost = 320, luck = 0.050, hop = 1.5, desc = 'Four leaves of pure luck.', color = Color3.fromRGB(58, 208, 122), color2 = Color3.fromRGB(190, 255, 170) },
	{ id = 'magnet', name = 'Magnet', cost = 280, luck = 0.040, hop = 2.2, desc = 'Pulls rare things toward you.', color = Color3.fromRGB(74, 107, 255), color2 = Color3.fromRGB(255, 90, 110) },
	{ id = 'spring', name = 'Spring Coil', cost = 260, luck = 0.040, hop = 4.5, desc = 'Coiled brass with a spring in its step.', color = Color3.fromRGB(230, 190, 90), color2 = Color3.fromRGB(255, 240, 190) },
	{ id = 'rocket', name = 'Rocket Booster', cost = 420, luck = 0.060, hop = 5.5, desc = 'A toy rocket that never quite lands.', color = Color3.fromRGB(255, 140, 60), color2 = Color3.fromRGB(255, 240, 220) },
	{ id = 'gong', name = 'Golden Gong', cost = 600, luck = 0.070, hop = 2.8, desc = 'One ring and the luck pours out.', color = Color3.fromRGB(255, 197, 61), color2 = Color3.fromRGB(180, 120, 20) },
	{ id = 'slingshot', name = 'Slingshot', cost = 340, luck = 0.045, hop = 4.0, desc = 'Stretch, snap, off it goes.', color = Color3.fromRGB(170, 110, 70), color2 = Color3.fromRGB(255, 110, 110) },
	{ id = 'pendulum', name = 'Pendulum', cost = 300, luck = 0.035, hop = 1.8, desc = 'Swings back and forth all day.', color = Color3.fromRGB(160, 170, 200), color2 = Color3.fromRGB(255, 197, 61) },
	{ id = 'tesla', name = 'Tesla Coil', cost = 750, luck = 0.080, hop = 5.0, desc = 'Crackles with pure luck.', color = Color3.fromRGB(150, 112, 255), color2 = Color3.fromRGB(64, 224, 255) },
}

local order: { string } = {}
local byId: { [string]: PartDef } = {}
for _, part in list do
	table.insert(order, part.id)
	byId[part.id] = part
end

return table.freeze({
	list = table.freeze(list),
	order = table.freeze(order),
	byId = table.freeze(byId),
	maxLevel = 10,
	costScale = 1.9,
	sellRate = 0.5,
	synergy = 0.25,
	padCount = 8,
})
