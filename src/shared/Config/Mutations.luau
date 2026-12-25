--!strict
export type MutationId = 'Golden' | 'Crystal' | 'Lava' | 'Rainbow' | 'Galaxy' | 'Prism'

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
}

local Mutations: any = {
	chance = 0.04,
	order = { 'Golden', 'Crystal', 'Lava', 'Rainbow', 'Galaxy', 'Prism' },
	defs = defs,
}

return table.freeze(Mutations)
