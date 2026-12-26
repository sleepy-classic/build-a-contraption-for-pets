--!strict

local Lighting = game:GetService('Lighting')
local Workspace = game:GetService('Workspace')
local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local LiveConfig = require(Config:WaitForChild('Live'))
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local Live: any = { current = nil }

local function nextRandom(): number
	return math.random()
end

local function clearSkyEffects()
	local effects = Workspace:FindFirstChild('SkyEffects')
	if effects then
		for _, child in effects:GetChildren() do
			child:Destroy()
		end
	end
end

local function addSkyPart(size: Vector3, color: Color3, cf: CFrame, material: Enum.Material?, transparency: number?)
	local effects = Workspace:FindFirstChild('SkyEffects')
	if not effects then
		return
	end
	local p = Instance.new('Part')
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Neon
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = transparency or 0
	p.Parent = effects
end

function Live.applySky(skyName: string?)
	clearSkyEffects()
	local cc = Lighting:FindFirstChild('SkyTint')
	if skyName == 'rainbow' then
		local colors = {
			Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 170, 70), Color3.fromRGB(255, 235, 90), Color3.fromRGB(110, 230, 120),
			Color3.fromRGB(80, 190, 255), Color3.fromRGB(120, 120, 255), Color3.fromRGB(210, 130, 255),
		}
		for ci, color in colors do
			local radius = 1600 - (ci - 1) * 70
			for seg = 0, 18 do
				local a = math.pi * seg / 18
				local pos = Vector3.new(math.cos(a) * radius, 1300 + math.sin(a) * radius * 0.8, -3400)
				addSkyPart(Vector3.new(58, 70, 70), color, CFrame.new(pos) * CFrame.Angles(0, 0, a + math.pi / 2), Enum.Material.Neon, 0.15)
			end
		end
		Lighting.ClockTime = 13
		Lighting.Brightness = 2.6
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(255, 240, 255)
			cc.Saturation = 0.25
		end
	elseif skyName == 'golden' then
		Lighting.ClockTime = 17.2
		Lighting.Brightness = 3.4
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(255, 225, 170)
			cc.Saturation = 0.15
		end
		addSkyPart(Vector3.new(420, 420, 420), Color3.fromRGB(255, 220, 120), CFrame.new(0, 1500, -2600), Enum.Material.Neon, 0)
	elseif skyName == 'storm' then
		Lighting.ClockTime = 19.5
		Lighting.Brightness = 2
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(210, 220, 255)
			cc.Saturation = 0.2
		end
		for i = 1, 16 do
			local x = -2400 + i * 300
			local y = 1200 + (i % 4) * 160
			local z = -2000 - (i % 3) * 400
			addSkyPart(Vector3.new(90, 90, 90), Color3.fromRGB(255, 220, 120), CFrame.new(x, y, z), Enum.Material.Neon, 0)
		end
	elseif skyName == 'fog' then
		Lighting.ClockTime = 10
		Lighting.Brightness = 2.2
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(240, 250, 255)
			cc.Saturation = 0.05
		end
		addSkyPart(Vector3.new(9000, 260, 9000), Color3.fromRGB(245, 250, 255), CFrame.new(0, 560, 0), Enum.Material.SmoothPlastic, 0.82)
		for i = 1, 10 do
			addSkyPart(Vector3.new(26, 26, 26), Color3.fromRGB(180, 255, 220), CFrame.new(-1200 + i * 250, 500 + (i % 3) * 40, -600 + (i % 4) * 300), Enum.Material.Neon, 0.5)
		end
	else
		Lighting.ClockTime = 17.3
		Lighting.Brightness = 2.5
		if cc and cc:IsA('ColorCorrectionEffect') then
			cc.TintColor = Color3.fromRGB(255, 244, 236)
			cc.Saturation = 0.18
		end
	end
end

function Live.startEvent(def: any?)
	if Game.eventState then
		return
	end
	local chosen = def or LiveConfig.events[math.random(1, #LiveConfig.events)]
	Live.current = chosen
	local duration = LiveConfig.eventDuration
	Game.eventState = { def = chosen, endsAtClock = os.clock() + duration, endsAt = os.time() + duration }
	Live.applySky(chosen.sky)
	Game.remotes.EventSync:FireAllClients({ active = true, id = chosen.id, name = chosen.name, desc = chosen.desc, endsAt = os.time() + duration })
end

function Live.endEvent()
	Live.current = nil
	Game.eventState = nil
	Live.applySky(nil)
	Game.remotes.EventSync:FireAllClients({ active = false })
end

function Live.startLoop()
	task.spawn(function()
		while true do
			task.wait(LiveConfig.eventInterval)
			local ready = false
			for _, player in Players:GetPlayers() do
				local state = Data.get(player)
				if state and state.flags.tutorialDone then
					ready = true
				end
			end
			if ready and not Game.eventState then
				Live.startEvent()
				task.wait(LiveConfig.eventDuration)
				Live.endEvent()
			end
		end
	end)
end

local function grantPet(state: any, rarity: string, player: Player): any
	local pet = Formula.pickPet(rarity, state.unlockedTiers, nextRandom)
	return Game.addPet(player, pet.id, rarity, nil)
end

local function grantDaily(player: Player, state: any)
	local flags = state.flags
	local now = os.time()
	local today = os.date('!%Y-%m-%d', now)
	if flags.lastDaily == today then
		Game.toast(player, 'Already claimed today. Come back tomorrow!')
		return
	end
	local yesterday = os.date('!%Y-%m-%d', now - 86400)
	if flags.lastDaily == yesterday then
		flags.streak = (flags.streak or 0) + 1
	else
		flags.streak = 1
	end
	local day = ((flags.streak - 1) % 7) + 1
	local reward = LiveConfig.daily[day]
	flags.lastDaily = today
	if reward.coins then
		state.coins += reward.coins
	end
	if reward.part then
		Game.grantPart(player, state, reward.part)
	end
	if reward.luckBoost then
		state.boosts.luckUntil = math.max(state.boosts.luckUntil or 0, now) + reward.luckBoost
	end
	if reward.coinsBoost then
		state.boosts.coinsUntil = math.max(state.boosts.coinsUntil or 0, now) + reward.coinsBoost
	end
	if reward.pet then
		local rarity = if reward.pet == 'rare' then 'Rare' else Formula.rollRarity(Formula.luck(state, Game.env(player)), false, nextRandom)
		grantPet(state, rarity, player)
	end
	Game.toast(player, 'Day ' .. tostring(day) .. ' reward: ' .. reward.label, 'good')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function grantPlaytime(player: Player, state: any, minutes: number)
	local session = Data.session(player)
	if not session then
		return
	end
	local gift = nil
	for _, entry in LiveConfig.playtime do
		if entry.minutes == minutes then
			gift = entry
			break
		end
	end
	if not gift then
		return
	end
	session.playtimeClaimed = session.playtimeClaimed or {}
	if session.playtimeClaimed[minutes] then
		Game.toast(player, 'Already claimed this session')
		return
	end
	local elapsed = os.time() - (session.joinAt or os.time())
	if elapsed < minutes * 60 then
		Game.toast(player, 'Play for ' .. tostring(minutes) .. ' minutes to claim')
		return
	end
	session.playtimeClaimed[minutes] = true
	if gift.coins then
		state.coins += gift.coins
	end
	if gift.luckyBalls then
		state.luckyBalls = math.min(Formula.luckyCap(state), state.luckyBalls + gift.luckyBalls)
	end
	if gift.luckBoost then
		state.boosts.luckUntil = math.max(state.boosts.luckUntil or 0, os.time()) + gift.luckBoost
	end
	Game.toast(player, 'Playtime gift: ' .. gift.label, 'good')
	Game.sync(player)
end

local function grantQuest(player: Player, state: any, questId: string)
	local quests = Game.ensureQuests(state, player.UserId)
	for _, item in quests.items do
		if item.id == questId then
			local def = LiveConfig.questById[questId]
			if item.claimed then
				return
			end
			if item.progress < def.goal then
				Game.toast(player, 'Quest not finished yet')
				return
			end
			item.claimed = true
			state.coins += def.coins
			Game.addSeasonXp(state, Extras.season.xp.quest)
			Game.toast(player, 'Quest done! +' .. Format.num(def.coins) .. ' coins', 'good')
			local allDone = true
			for _, other in quests.items do
				if not other.claimed then
					allDone = false
				end
			end
			if allDone and not quests.allClaimed then
				quests.allClaimed = true
				state.coins += LiveConfig.questAllBonus.coins
				state.luckyBalls = math.min(Formula.luckyCap(state), state.luckyBalls + (LiveConfig.questAllBonus.luckyBalls or 0))
				Game.toast(player, 'All 3 quests done! Bonus claimed', 'good')
			end
			Game.sync(player)
			return
		end
	end
end

local function spinWheel(player: Player, state: any)
	local flags = state.flags
	local today = os.date('!%Y-%m-%d')
	if flags.lastWheel == today then
		Game.toast(player, 'Already spun today. Come back tomorrow!')
		return
	end
	local prizes = ExtrasAny.wheel.prizes
	local total = 0
	for _, prize in prizes do
		total += prize.weight or 1
	end
	local roll = math.random() * total
	local acc = 0
	local chosen: any = prizes[1]
	for _, prize in prizes do
		acc += prize.weight or 1
		if roll < acc then
			chosen = prize
			break
		end
	end
	flags.lastWheel = today
	local label = 'Prize'
	if chosen.kind == 'coins' then
		state.coins += chosen.amount
		label = Format.num(chosen.amount) .. ' coins'
	elseif chosen.kind == 'gears' then
		state.gears = (state.gears or 0) + chosen.amount
		label = tostring(chosen.amount) .. ' Gears'
	elseif chosen.kind == 'pet' then
		local rarity = tostring(chosen.rarity or 'Rare')
		local pet = Formula.pickPet(rarity, state.unlockedTiers, nextRandom)
		Game.addPet(player, pet.id, rarity, nil)
		label = rarity .. ' ' .. pet.name
	elseif chosen.kind == 'luck' then
		state.boosts.luckUntil = math.max(state.boosts.luckUntil or 0, os.time()) + chosen.seconds
		label = 'x2 Luck boost'
	elseif chosen.kind == 'lucky' then
		state.luckyBalls = math.min(Formula.luckyCap(state), state.luckyBalls + 1)
		label = 'Lucky Ball'
	end
	state.stats.wheelSpins += 1
	Game.addSeasonXp(state, Extras.season.xp.wheel)
	Game.toast(player, 'Wheel prize: ' .. label, 'good')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function claimOffline(player: Player, state: any)
	local offer = math.floor(tonumber(state.flags.offlineOffer) or 0)
	if offer <= 0 then
		Game.toast(player, 'Nothing to collect yet')
		return
	end
	state.flags.offlineOffer = 0
	state.coins += offer
	Game.toast(player, 'Collected ' .. Format.num(offer) .. ' offline coins', 'good')
	Game.sync(player)
end

function Live.handleClaim(player: Player, claimId: string): boolean
	local state = Data.get(player)
	if not state then
		return false
	end
	if claimId == 'offline' then
		claimOffline(player, state)
		return true
	end
	if claimId == 'wheel' then
		spinWheel(player, state)
		return true
	end
	if claimId == 'tutorial' then
		state.flags.tutorialDone = true
		Game.sync(player)
		return true
	end
	if claimId == 'daily' then
		grantDaily(player, state)
		return true
	end
	if claimId == 'lucky' then
		if state.flags.luckyReady then
			Game.toast(player, 'Lucky ball is already armed for the next launch')
			return true
		end
		if state.luckyBalls < 1 then
			Game.toast(player, 'No lucky balls charged yet')
			return true
		end
		state.luckyBalls -= 1
		state.flags.luckyReady = true
		Game.toast(player, 'Lucky ball armed! Next launch has 5x Luck', 'good')
		Game.sync(player)
		return true
	end
	if string.sub(claimId, 1, 6) == 'index:' then
		local need = tonumber(string.sub(claimId, 7))
		if not need then
			return false
		end
		local reward: any = nil
		for _, entry in Extras.indexRewards do
			if entry.need == need then
				reward = entry
			end
		end
		if not reward then
			return false
		end
		state.flags.indexClaimed = state.flags.indexClaimed or {}
		if state.flags.indexClaimed[need] then
			return true
		end
		if Formula.indexCount(state) < need then
			Game.toast(player, 'Discover ' .. tostring(need) .. ' pets first', 'warn')
			return true
		end
		state.flags.indexClaimed[need] = true
		if reward.coins then
			state.coins += reward.coins
		end
		if reward.gears then
			state.gears = (state.gears or 0) + reward.gears
		end
		if reward.luck then
			state.flags.indexLuck = (state.flags.indexLuck or 0) + reward.luck
		end
		Game.toast(player, 'Index reward claimed!', 'good')
		Game.sync(player)
		return true
	end
	if string.sub(claimId, 1, 9) == 'playtime:' then
		local minutes = tonumber(string.sub(claimId, 10))
		if minutes then
			grantPlaytime(player, state, minutes)
		end
		return true
	end
	if string.sub(claimId, 1, 6) == 'quest:' then
		grantQuest(player, state, string.sub(claimId, 7))
		return true
	end
	if string.sub(claimId, 1, 5) == 'gift:' then
		local index = tonumber(string.sub(claimId, 6))
		if not index then
			return true
		end
		local gifts = state.flags.gifts
		local gift = gifts and gifts[index]
		if not gift then
			return true
		end
		local coins = tonumber(gift.coins) or 0
		state.coins += coins
		table.remove(gifts, index)
		Game.toast(player, 'Gift from ' .. tostring(gift.from) .. ': +' .. Format.num(coins) .. ' coins', 'good')
		Game.sync(player)
		return true
	end
	if string.sub(claimId, 1, 9) == 'contract:' then
		local id = string.sub(claimId, 10)
		local def = Game.contractDef(id)
		if not def then
			return true
		end
		local contracts = Game.ensureContracts(state, player.UserId)
		for _, item in contracts.items do
			if item.id == id then
				if item.claimed then
					return true
				end
				if Game.contractProgress(state, item) < def.goal then
					Game.toast(player, 'Contract not finished yet', 'warn')
					return true
				end
				item.claimed = true
				state.coins += def.coins or 0
				if def.gears then
					state.gears = (state.gears or 0) + def.gears
				end
				Game.addSeasonXp(state, Extras.season.xp.quest)
				Game.toast(player, 'Contract complete: ' .. def.name, 'good')
				Game.sync(player)
				return true
			end
		end
		return true
	end
	return false
end

return Live
