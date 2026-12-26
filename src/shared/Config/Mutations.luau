--!strict
export type MutationId = 'Golden' | 'Crystal' | 'Lava' | 'Rainbow' | 'Galaxy' | 'Prism' | 'Frost' | 'Ember' | 'Mint' | 'Shadow' | 'Royal' | 'Toxic'

export type MutationDef = {
	mult: number,
	weight: number,
	color: Color3,
	desc: string,
}

local defs: { [string]: MutationDef } = {
	Golden = { mult = 2, weight = 50, color = Color3.fromRGB(255, 197, 61), desc = 'x2 coins' },
	Crystal = { mult = 3, weight = 25, color = Color3.fromRGB(120, 225, 255), desc = 'x3 coins' },
	Lava = { mult = 4, weight = 18, color = Color3.fromRGB(255, 110, 40), desc = 'x4 coins' },
	Rainbow = { mult = 6, weight = 7, color = Color3.fromRGB(255, 130, 255), desc = 'x6 coins' },
	Galaxy = { mult = 5, weight = 4, color = Color3.fromRGB(150, 112, 255), desc = 'x5 coins' },
	Prism = { mult = 8, weight = 2, color = Color3.fromRGB(120, 255, 210), desc = 'x8 coins' },
	Frost = { mult = 3, weight = 16, color = Color3.fromRGB(170, 230, 255), desc = 'x3 coins, icy shell' },
	Ember = { mult = 3, weight = 14, color = Color3.fromRGB(255, 140, 70), desc = 'x3 coins, warm glow' },
	Mint = { mult = 2, weight = 20, color = Color3.fromRGB(150, 245, 200), desc = 'x2 coins, fresh coat' },
	Shadow = { mult = 5, weight = 8, color = Color3.fromRGB(110, 96, 150), desc = 'x5 coins, dark aura' },
	Royal = { mult = 6, weight = 5, color = Color3.fromRGB(255, 210, 120), desc = 'x6 coins, royal trim' },
	Toxic = { mult = 4, weight = 11, color = Color3.fromRGB(150, 255, 90), desc = 'x4 coins, bubbling coat' },
}

local Mutations: any = {
	chance = 0.04,
	order = { 'Golden', 'Crystal', 'Lava', 'Rainbow', 'Galaxy', 'Prism', 'Frost', 'Ember', 'Mint', 'Shadow', 'Royal', 'Toxic' },
	defs = defs,
}

return table.freeze(Mutations)
