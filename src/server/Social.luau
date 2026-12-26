--!strict

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local Rarities = require(Config:WaitForChild('Rarities'))

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local Social = {}

function Social.handleVisit(player: Player, targetUserId: any)
	local state = Data.get(player)
	if not state or type(targetUserId) ~= 'number' then
		return
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then
		Game.toast(player, 'That player is no longer here')
		return
	end
	World.teleport(player, targetUserId)
	state.stats.visits += 1
	Game.bumpQuest(state, 'visits', 1)
	local today = os.date('!%Y-%m-%d')
	local yesterday = os.date('!%Y-%m-%d', os.time() - 86400)
	if state.flags.lastVisit ~= today then
		if state.flags.lastVisit == yesterday then
			state.flags.visitStreak = (state.flags.visitStreak or 0) + 1
		else
			state.flags.visitStreak = 1
		end
		state.flags.lastVisit = today
		local reward = 300 + 200 * math.min(state.flags.visitStreak, 7)
		state.coins += reward
		Game.toast(player, 'Visit streak ' .. tostring(state.flags.visitStreak) .. '! +' .. Format.num(reward) .. ' coins', 'good')
	end
	Game.toast(player, 'Visiting ' .. target.DisplayName .. "'s workshop", 'info')
	Game.sync(player)
end

function Social.handleGuest(player: Player, targetUserId: any, text: any)
	local state = Data.get(player)
	if not state or type(targetUserId) ~= 'number' or type(text) ~= 'string' then
		return
	end
	local cleaned = string.sub(text, 1, 40)
	if #cleaned < 2 then
		return
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then
		Game.toast(player, 'That player is no longer here', 'warn')
		return
	end
	local ownerState = Data.get(target)
	if not ownerState then
		return
	end
	ownerState.flags.guestbook = ownerState.flags.guestbook or {}
	table.insert(ownerState.flags.guestbook, { from = player.DisplayName, text = cleaned })
	while #ownerState.flags.guestbook > 8 do
		table.remove(ownerState.flags.guestbook, 1)
	end
	Game.toast(player, 'Signed ' .. target.DisplayName .. "'s guestbook", 'good')
	Game.toast(target, player.DisplayName .. ' signed your guestbook: ' .. cleaned, 'info')
	Game.sync(target)
	Game.sync(player)
end

function Social.handleLike(player: Player, targetUserId: any)
	local state = Data.get(player)
	if not state or type(targetUserId) ~= 'number' then
		return
	end
	local today = os.date('!%Y-%m-%d')
	state.flags.likedBases = state.flags.likedBases or {}
	local key = tostring(targetUserId)
	if state.flags.likedBases[key] == today then
		Game.toast(player, 'You already liked this workshop today')
		return
	end
	state.flags.likedBases[key] = today
	local owner = Players:GetPlayerByUserId(targetUserId)
	if owner then
		local ownerState = Data.get(owner)
		if ownerState then
			ownerState.coins += 500
			ownerState.flags.likes = (ownerState.flags.likes or 0) + 1
			local likes = ownerState.flags.likes
			local milestone = 0
			for _, m in { 10, 50, 100, 250 } do
				if likes >= m then
					milestone = m
				end
			end
			if milestone > (ownerState.flags.likeMilestone or 0) then
				ownerState.flags.likeMilestone = milestone
				local bonus = milestone * 100
				ownerState.coins += bonus
				ownerState.gears = (ownerState.gears or 0) + (if milestone >= 50 then 2 else 1)
				Game.toast(owner, 'Like milestone ' .. tostring(milestone) .. '! +' .. Format.num(bonus) .. ' coins', 'good')
			end
			Game.toast(owner, player.DisplayName .. ' liked your workshop! +500 coins', 'good')
			Game.sync(owner)
		end
	end
	if not state.flags.liked then
		state.flags.liked = true
		state.coins += 1000
		state.luckyBalls = math.min(Formula.luckyCap(state), state.luckyBalls + 1)
		Game.toast(player, 'Thanks for the like! +1,000 coins and a Lucky Ball', 'good')
	end
	Game.sync(player)
end

function Social.startLoop()
	task.spawn(function()
		while true do
			task.wait(0.5)
			if Game.remotes then
				local entries = {}
				local covers = {}
				for _, player in Players:GetPlayers() do
					local state = Data.get(player)
					if state then
						local cover = state.flags and state.flags.cover
						if type(cover) == 'table' then
							covers[tostring(player.UserId)] = {
								filter = tostring(cover.filter or 'None'),
								image = tostring(cover.image or ''),
							}
						end
						local luck = Formula.luck(state, Game.env(player))
						local best = 0
						for _, entry in state.pets do
							local def = Rarities.defs[entry.rarity]
							if def and def.index > best then
								best = def.index
							end
						end
						table.insert(entries, {
							name = player.DisplayName,
							userId = player.UserId,
							luck = luck,
							rarest = best,
							pets = state.stats.petsCaught or 0,
							overclocks = state.stats.overclocks or 0,
							gears = state.gears or 0,
							ascension = state.ascension or 0,
						})
					end
				end
				local function top(field: string, format: string): { any }
					local sorted = table.clone(entries)
					table.sort(sorted, function(a, b)
						return (a[field] or 0) > (b[field] or 0)
					end)
					local out = {}
					for i = 1, math.min(5, #sorted) do
						local value = sorted[i][field]
						local label = if format == 'luck'
							then Format.luck(value) .. ' Luck'
							elseif format == 'rarest' then (Rarities.order[value] or 'None') .. ' pet'
							elseif format == 'gears' then Format.num(value) .. ' Gears'
							else Format.num(value)
						out[i] = {
							name = sorted[i].name,
							userId = sorted[i].userId,
							value = value,
							label = label,
						}
					end
					return out
				end
				Game.remotes.LeaderboardSync:FireAllClients({
					luck = top('luck', 'luck'),
					rarest = top('rarest', 'rarest'),
					pets = top('pets', 'num'),
					overclocks = top('overclocks', 'num'),
					gears = top('gears', 'gears'),
					ascension = top('ascension', 'num'),
					covers = covers,
				})
			end
		end
	end)
end

return Social
