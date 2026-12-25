--!strict

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local DataStoreService = game:GetService('DataStoreService')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Format = require(Shared:WaitForChild('Format'))
local Extras = require(Config:WaitForChild('Extras'))

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local Guild = {}

local store = DataStoreService:GetDataStore('Guilds_v1')
local cache: { [string]: any } = {}
local ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'

local function levelOf(bank: number): number
	return math.clamp(math.floor(bank / Extras.guild.bankPerLevel), 0, Extras.guild.maxLevel)
end

local function bonusOf(bank: number): number
	return levelOf(bank) * Extras.guild.luckPerLevel
end

local function storeKey(code: string): string
	return 'g_' .. code
end

local function normalize(code: string): string
	local cleaned = string.gsub(code, '[^%w]', '')
	local trimmed = string.sub(string.upper(cleaned), 1, 12)
	return trimmed
end

local function memberCount(guild: any): number
	local count = 0
	for _, _info in guild.members do
		count += 1
	end
	return count
end

local function loadGuild(code: string): any?
	if cache[code] then
		return cache[code]
	end
	local ok, result = pcall(function()
		return store:GetAsync(storeKey(code))
	end)
	if ok and type(result) == 'table' then
		result.members = result.members or {}
		result.bank = result.bank or 0
		cache[code] = result
		return result
	end
	return nil
end

local function saveGuild(guild: any)
	cache[guild.id] = guild
	pcall(function()
		store:SetAsync(storeKey(guild.id), guild)
	end)
end

local function generateCode(): string
	for _ = 1, 30 do
		local chars = {}
		for i = 1, Extras.guild.codeLength do
			local idx = math.random(1, #ALPHABET)
			chars[i] = string.sub(ALPHABET, idx, idx)
		end
		local code = table.concat(chars)
		if not loadGuild(code) then
			return code
		end
	end
	return 'GUILD'
end

function Guild.sendState(player: Player)
	if not Game.remotes then
		return
	end
	local state = Data.get(player)
	local payload: any = { guild = nil }
	local code = if state and state.flags then state.flags.guild else nil
	if type(code) == 'string' and code ~= '' then
		local guild = loadGuild(code)
		if guild then
			local members = {}
			for _, info in guild.members do
				table.insert(members, {
					userId = info.userId,
					name = info.name or 'Player',
					owner = info.userId == guild.owner,
				})
			end
			local level = levelOf(guild.bank or 0)
			payload.guild = {
				id = guild.id,
				name = guild.name,
				level = level,
				bank = guild.bank or 0,
				next = (level + 1) * Extras.guild.bankPerLevel,
				bonus = bonusOf(guild.bank or 0),
				maxLevel = Extras.guild.maxLevel,
				owner = guild.owner == player.UserId,
				members = members,
			}
			World.updateGuild(player.UserId, guild)
		else
			state.flags.guild = ''
			state.flags.guildBonus = 0
			World.updateGuild(player.UserId, nil)
		end
	else
		World.updateGuild(player.UserId, nil)
	end
	Game.remotes.GuildSync:FireClient(player, payload)
end

local function refreshMembers(guild: any)
	local bonus = bonusOf(guild.bank or 0)
	for _, member in Players:GetPlayers() do
		local state = Data.get(member)
		if state and state.flags.guild == guild.id then
			state.flags.guildBonus = bonus
			World.updateGuild(member.UserId, guild)
			Game.sync(member)
			Guild.sendState(member)
		end
	end
end

local function createGuild(player: Player, state: any, rawName: any)
	if type(rawName) ~= 'string' then
		return
	end
	local name = string.sub(rawName, 1, 20)
	if #name < 3 then
		Game.toast(player, 'Guild name needs at least 3 letters', 'warn')
		return
	end
	if type(state.flags.guild) == 'string' and state.flags.guild ~= '' and loadGuild(state.flags.guild) then
		Game.toast(player, 'Leave your guild first', 'warn')
		return
	end
	local code = generateCode()
	local guild = {
		id = code,
		name = name,
		owner = player.UserId,
		ownerName = player.DisplayName,
		bank = 0,
		created = os.time(),
		members = {
			[tostring(player.UserId)] = { userId = player.UserId, name = player.DisplayName, joined = os.time() },
		},
	}
	saveGuild(guild)
	state.flags.guild = code
	state.flags.guildBonus = 0
	Game.toast(player, 'Guild created! Code: ' .. code, 'good')
	World.updateGuild(player.UserId, guild)
	Game.sync(player)
	Guild.sendState(player)
end

local function joinGuild(player: Player, state: any, rawCode: any)
	if type(rawCode) ~= 'string' then
		return
	end
	local code = normalize(rawCode)
	if code == '' then
		return
	end
	if type(state.flags.guild) == 'string' and state.flags.guild ~= '' and loadGuild(state.flags.guild) then
		Game.toast(player, 'Leave your guild first', 'warn')
		return
	end
	local guild = loadGuild(code)
	if not guild then
		Game.toast(player, 'No guild with that code', 'warn')
		return
	end
	local key = tostring(player.UserId)
	if not guild.members[key] then
		if memberCount(guild) >= Extras.guild.maxMembers then
			Game.toast(player, 'That guild is full', 'warn')
			return
		end
		guild.members[key] = { userId = player.UserId, name = player.DisplayName, joined = os.time() }
		saveGuild(guild)
	end
	state.flags.guild = code
	state.flags.guildBonus = bonusOf(guild.bank or 0)
	Game.toast(player, 'Joined ' .. guild.name .. '!', 'good')
	refreshMembers(guild)
	Game.sync(player)
end

local function leaveGuild(player: Player, state: any)
	local code = state.flags.guild
	if type(code) ~= 'string' or code == '' then
		return
	end
	local guild = loadGuild(code)
	state.flags.guild = ''
	state.flags.guildBonus = 0
	World.updateGuild(player.UserId, nil)
	if guild then
		guild.members[tostring(player.UserId)] = nil
		if memberCount(guild) == 0 then
			cache[guild.id] = nil
			pcall(function()
				store:RemoveAsync(storeKey(guild.id))
			end)
		else
			if guild.owner == player.UserId then
				for _, info in guild.members do
					guild.owner = info.userId
					guild.ownerName = info.name
					break
				end
			end
			saveGuild(guild)
			refreshMembers(guild)
		end
	end
	Game.toast(player, 'Left your guild', 'info')
	Game.sync(player)
	Guild.sendState(player)
end

local function donate(player: Player, state: any, rawAmount: any)
	local code = state.flags.guild
	if type(code) ~= 'string' or code == '' then
		return
	end
	local guild = loadGuild(code)
	if not guild then
		return
	end
	local amount = math.floor(tonumber(rawAmount) or 0)
	if amount < 10 or amount > 1000000000 then
		return
	end
	if state.coins < amount then
		Game.toast(player, 'Not enough coins', 'warn')
		return
	end
	state.coins -= amount
	guild.bank = (guild.bank or 0) + amount
	saveGuild(guild)
	Game.toast(player, 'Donated ' .. Format.num(amount) .. ' to ' .. guild.name, 'good')
	refreshMembers(guild)
end

function Guild.handle(player: Player, action: any, a: any, _b: any)
	if type(action) ~= 'string' then
		return
	end
	local state = Data.get(player)
	if not state then
		return
	end
	if action == 'sync' then
		Guild.sendState(player)
	elseif action == 'create' then
		createGuild(player, state, a)
	elseif action == 'join' then
		joinGuild(player, state, a)
	elseif action == 'leave' then
		leaveGuild(player, state)
	elseif action == 'donate' then
		donate(player, state, a)
	end
end

return Guild
