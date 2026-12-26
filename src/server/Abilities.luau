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

local Abilities = {}

function Abilities.cooldownLeft(state: any): number
	local readyAt = (tonumber(state.flags.abilityAt) or 0) + ExtrasAny.abilities.cooldown
	return math.max(0, math.floor(readyAt - os.time()))
end

function Abilities.use(player: Player): boolean
	local state = Data.get(player)
	if not state then
		return false
	end
	local companion = Formula.companionActive(state)
	if not companion then
		Game.toast(player, 'Equip a companion pet first', 'warn')
		return false
	end
	local persona = companion.persona
	local def = if type(persona) == 'string' then ExtrasAny.abilities.defs[persona] else nil
	if not def then
		Game.toast(player, 'This companion has no personality yet', 'info')
		return false
	end
	local now = os.time()
	local left = Abilities.cooldownLeft(state)
	if left > 0 then
		Game.toast(player, def.name .. ' is ready in ' .. tostring(left) .. 's', 'info')
		return false
	end
	state.flags.abilityAt = now
	local kind = def.kind
	local msg = def.desc or ''
	if kind == 'coins' or kind == 'crit' then
		local seconds = tonumber(def.power) or 60
		local amount = math.max(50, math.floor(Formula.cps(state, Game.env(player)) * seconds))
		if kind == 'crit' then
			amount = math.floor(amount * Extras.crit.sellMult)
			msg = 'Coin crit! +' .. Format.num(amount) .. ' coins'
		else
			msg = '+' .. Format.num(amount) .. ' coins'
		end
		state.coins += amount
	elseif kind == 'luck' or kind == 'speed' or kind == 'mutation' then
		local seconds = math.max(10, math.floor(tonumber(def.seconds) or 120))
		if kind == 'luck' then
			state.boosts.luckUntil = math.max(tonumber(state.boosts.luckUntil) or 0, now) + seconds
		elseif kind == 'speed' then
			state.boosts.speedUntil = math.max(tonumber(state.boosts.speedUntil) or 0, now) + seconds
		else
			state.boosts.mutationUntil = math.max(tonumber(state.boosts.mutationUntil) or 0, now) + seconds
		end
	elseif kind == 'treasure' then
		local t = ExtrasAny.treasure
		local low = math.floor(tonumber(t.minCoins) or 800)
		local high = math.floor(tonumber(t.maxCoins) or 6000)
		local coins = math.random(low, math.max(low, high))
		state.coins += coins
		msg = 'Found ' .. Format.num(coins) .. ' coins'
		if math.random() < (tonumber(t.gearChance) or 0.25) then
			state.gears = (state.gears or 0) + 1
			msg ..= ' + 1 Gear'
		end
		if math.random() < (tonumber(t.luckyChance) or 0.1) then
			state.luckyBalls = math.min(Formula.luckyCap(state), (state.luckyBalls or 0) + 1)
			msg ..= ' + 1 Lucky Ball'
		end
	elseif kind == 'feeder' then
		local fed = 0
		for _ = 1, 2 do
			local picked = nil
			for _, pet in state.pets do
				if (pet.grow or 0) < Extras.grow.max and (picked == nil or (pet.grow or 0) < (picked.grow or 0)) then
					picked = pet
				end
			end
			if picked then
				picked.grow = (picked.grow or 0) + 1
				state.stats.feeds = (state.stats.feeds or 0) + 1
				fed += 1
			end
		end
		msg = 'Fed ' .. tostring(fed) .. ' pets for free'
		if fed > 0 then
			World.updateBase(player.UserId, state)
		end
	elseif kind == 'affinity' then
		local cap = ExtrasAny.affinity.maxLevel * ExtrasAny.affinity.pointsPerLevel
		for _, entry in state.pets do
			entry.affinity = math.min(cap, (entry.affinity or 0) + 6)
		end
		msg = 'Every pet gained +6 affinity'
	elseif kind == 'lucky' then
		if (state.luckyBalls or 0) < Formula.luckyCap(state) then
			state.luckyBalls = (state.luckyBalls or 0) + 1
			msg = 'Lucky Ball charged!'
		else
			state.coins += 1500
			msg = 'Lucky Balls full, +1,500 coins instead'
		end
	end
	local voice = tostring(def.voice or '...')
	Game.toast(player, 'Companion "' .. voice .. '"  ' .. def.name .. ' - ' .. msg, 'good')
	Game.sync(player)
	return true
end

return Abilities
