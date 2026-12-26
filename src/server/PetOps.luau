--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras
local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local PetOps = {}

local function nextRandom(): number
	return math.random()
end

local function findEntry(state: any, petId: string, mutation: string?): any?
	for _, entry in state.pets do
		if entry.petId == petId and (entry.mutation or '') == (mutation or '') then
			return entry
		end
	end
	return nil
end

function PetOps.applyCompanionAttr(player: Player, state: any?)
	local character = player.Character
	if not character then
		return
	end
	local entry = if state then Formula.companionActive(state) else nil
	if entry then
		character:SetAttribute('Companion', entry.petId .. '|' .. (entry.mutation or '') .. '|' .. (entry.hat or '') .. '|' .. tostring(entry.evo or 0))
	else
		character:SetAttribute('Companion', '')
	end
end

local function feed(player: Player, petId: string, mutation: string?)
	local state = Data.get(player)
	if not state then
		return
	end
	local entry = findEntry(state, petId, mutation)
	if not entry then
		return
	end
	local grow = entry.grow or 0
	local cost = Formula.feedCost(entry.rarity, grow)
	if not cost then
		Game.toast(player, 'Already fully grown', 'info')
		return
	end
	if state.coins < cost then
		Game.toast(player, 'Not enough coins to feed', 'warn')
		return
	end
	state.coins -= cost
	entry.grow = grow + 1
	state.stats.feeds += 1
	Game.bumpQuest(state, 'feeds', 1)
	Game.toast(player, 'Your pet grew to size ' .. tostring(grow + 1), 'good')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function equip(player: Player, petId: string, mutation: string?)
	local state = Data.get(player)
	if not state then
		return
	end
	if petId == '' then
		state.flags.companion = { petId = '', mutation = '' }
		PetOps.applyCompanionAttr(player, state)
		Game.toast(player, 'Companion unequipped', 'info')
		Game.sync(player)
		return
	end
	local entry = findEntry(state, petId, mutation)
	if not entry then
		return
	end
	state.flags.companion = { petId = entry.petId, mutation = entry.mutation or '' }
	PetOps.applyCompanionAttr(player, state)
	Game.toast(player, 'Companion equipped!', 'good')
	Game.sync(player)
end

local function fuse(player: Player, rarity: string)
	local state = Data.get(player)
	if not state then
		return
	end
	local nextRarity = Formula.fuseNextRarity(rarity)
	if not nextRarity then
		return
	end
	local available = 0
	for _, entry in state.pets do
		if entry.rarity == rarity then
			available += entry.count
		end
	end
	if available < 3 then
		Game.toast(player, 'You need 3 ' .. rarity .. ' pets to fuse', 'warn')
		return
	end
	local need = 3
	for _, entry in state.pets do
		if entry.rarity == rarity and need > 0 then
			local take = math.min(entry.count, need)
			entry.count -= take
			need -= take
		end
	end
	for i = #state.pets, 1, -1 do
		if state.pets[i].count <= 0 then
			table.remove(state.pets, i)
		end
	end
	local pet = Formula.pickPet(nextRarity, state.unlockedTiers, nextRandom)
	local mutation: string? = nil
	if math.random() * 100 < Extras.fuse.mutationChance then
		mutation = Formula.rollMutationWithChance(1, nextRandom)
	end
	local status = Game.grantPet(state, pet.id, nextRarity, mutation, 0)
	state.stats.fusions += 1
	local label = 'Fused into ' .. pet.name
	if mutation then
		label ..= ' (' .. string.upper(mutation) .. ')'
	end
	if status == 'sold' then
		label ..= ' - base full, sold'
	end
	Game.toast(player, label, 'good')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function cycleHat(player: Player, petId: string, mutation: string?)
	local state = Data.get(player)
	if not state then
		return
	end
	local entry = findEntry(state, petId, mutation)
	if not entry then
		return
	end
	local options = { '' }
	for _, hatId in ExtrasAny.hats.order do
		if Formula.hatUnlocked(state, hatId) then
			table.insert(options, hatId)
		end
	end
	local current = entry.hat or ''
	local idx = table.find(options, current) or 0
	local nextHat = options[(idx % #options) + 1]
	if nextHat == '' then
		entry.hat = nil
		Game.toast(player, 'Hat removed', 'info')
	else
		entry.hat = nextHat
		local def = ExtrasAny.hats.defs[nextHat]
		Game.toast(player, 'Equipped ' .. (if def then def.name else nextHat), 'good')
	end
	PetOps.applyCompanionAttr(player, state)
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function rerollTrait(player: Player, petId: string, mutation: string?)
	local state = Data.get(player)
	if not state then
		return
	end
	local entry = findEntry(state, petId, mutation)
	if not entry then
		return
	end
	local cost = ExtrasAny.traits.rerollCost
	if state.coins < cost then
		Game.toast(player, 'Not enough coins to reroll trait', 'warn')
		return
	end
	state.coins -= cost
	local trait = Game.rollTrait()
	entry.trait = trait
	if trait then
		local def = ExtrasAny.traits.defs[trait]
		Game.toast(player, 'New trait: ' .. (if def then def.name else trait), 'good')
	else
		Game.toast(player, 'Rerolled: no trait this time', 'info')
	end
	Game.sync(player)
end

local function evolve(player: Player, petId: string, mutation: string?)
	local state = Data.get(player)
	if not state then
		return
	end
	local entry = findEntry(state, petId, mutation)
	if not entry then
		return
	end
	local evo = entry.evo or 0
	if (entry.grow or 0) < Extras.grow.max then
		Game.toast(player, 'Grow this pet to size ' .. tostring(Extras.grow.max) .. ' first', 'warn')
		return
	end
	if evo >= Extras.evolution.max then
		Game.toast(player, 'This pet is fully evolved', 'info')
		return
	end
	local cost = Formula.evolutionCost(evo)
	if state.coins < cost then
		Game.toast(player, 'Not enough coins to evolve', 'warn')
		return
	end
	state.coins -= cost
	entry.evo = evo + 1
	state.stats.evolutions = (state.stats.evolutions or 0) + 1
	Game.toast(player, 'Evolved to stage ' .. tostring(evo + 1) .. '! +5% coins and luck', 'good')
	PetOps.applyCompanionAttr(player, state)
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function craftMutation(player: Player, petId: string, mutation: string?)
	local state = Data.get(player)
	if not state then
		return
	end
	local entry = findEntry(state, petId, mutation)
	if not entry then
		return
	end
	if entry.mutation then
		Game.toast(player, 'That pet already has a mutation', 'info')
		return
	end
	local essenceCost = ExtrasAny.crafting.essenceCost
	local coinCost = ExtrasAny.crafting.coinCost
	if (state.essence or 0) < essenceCost then
		Game.toast(player, 'Need ' .. tostring(essenceCost) .. ' mutation essence (sell mutated pets)', 'warn')
		return
	end
	if state.coins < coinCost then
		Game.toast(player, 'Not enough coins to craft', 'warn')
		return
	end
	state.essence = (state.essence or 0) - essenceCost
	state.coins -= coinCost
	local rolled = Formula.rollMutationWithChance(1, nextRandom) or 'Golden'
	entry.mutation = rolled
	Game.toast(player, 'Crafted mutation: ' .. string.upper(rolled) .. '!', 'good')
	PetOps.applyCompanionAttr(player, state)
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function sellPet(player: Player, petId: string, mutation: string?, all: boolean)
	local state = Data.get(player)
	if not state then
		return
	end
	local entry = findEntry(state, petId, mutation)
	if not entry then
		return
	end
	local count = if all then entry.count or 1 else 1
	local value = Formula.sellValue(entry.rarity, entry.mutation) * count
	entry.count -= count
	if entry.count <= 0 then
		for i = #state.pets, 1, -1 do
			if state.pets[i] == entry then
				table.remove(state.pets, i)
			end
		end
		local comp = state.flags.companion
		if comp and comp.petId == entry.petId and (comp.mutation or '') == (entry.mutation or '') then
			state.flags.companion = { petId = '', mutation = '' }
			PetOps.applyCompanionAttr(player, state)
		end
	end
	state.coins += value
	state.stats.sold = (state.stats.sold or 0) + count
	if entry.mutation then
		state.essence = (state.essence or 0) + ExtrasAny.crafting.essencePerMutation * count
	end
	Game.toast(player, 'Sold for +' .. Format.num(value) .. ' coins', 'good')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

function PetOps.handle(player: Player, action: any, a: any, b: any)
	if type(action) ~= 'string' then
		return
	end
	if action == 'feed' and type(a) == 'string' then
		feed(player, a, if type(b) == 'string' then b else nil)
	elseif action == 'equip' and type(a) == 'string' then
		equip(player, a, if type(b) == 'string' then b else nil)
	elseif action == 'unequip' then
		equip(player, '', nil)
	elseif action == 'fuse' and type(a) == 'string' then
		fuse(player, a)
	elseif action == 'hat' and type(a) == 'string' then
		cycleHat(player, a, if type(b) == 'string' then b else nil)
	elseif action == 'reroll' and type(a) == 'string' then
		rerollTrait(player, a, if type(b) == 'string' then b else nil)
	elseif action == 'sell' and type(a) == 'string' then
		sellPet(player, a, if type(b) == 'string' then b else nil, false)
	elseif action == 'sellall' and type(a) == 'string' then
		sellPet(player, a, if type(b) == 'string' then b else nil, true)
	elseif action == 'evolve' and type(a) == 'string' then
		evolve(player, a, if type(b) == 'string' then b else nil)
	elseif action == 'craft' and type(a) == 'string' then
		craftMutation(player, a, if type(b) == 'string' then b else nil)
	end
end

return PetOps
