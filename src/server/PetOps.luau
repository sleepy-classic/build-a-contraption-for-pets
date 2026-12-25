--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Extras = require(Config:WaitForChild('Extras'))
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
		character:SetAttribute('Companion', entry.petId .. '|' .. (entry.mutation or ''))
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
	end
end

return PetOps
