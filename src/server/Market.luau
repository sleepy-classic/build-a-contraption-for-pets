--!strict

local Players = game:GetService('Players')
local DataStoreService = game:GetService('DataStoreService')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local Extras = require(Config:WaitForChild('Extras'))
local Pets = require(Config:WaitForChild('Pets'))
local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local Market = {}

local listingStore = DataStoreService:GetDataStore('MarketListings_v1')
local mailStore = DataStoreService:GetDataStore('MarketMail_v1')
local PAGE_SIZE = 8
local pruned: { any } = {}

local function loadMail(userId: number): any
	local ok, result = pcall(function()
		return mailStore:GetAsync('u_' .. tostring(userId))
	end)
	if ok and type(result) == 'table' then
		return { coins = result.coins or 0, pets = result.pets or {} }
	end
	return { coins = 0, pets = {} }
end

local function saveMail(userId: number, mail: any)
	pcall(function()
		mailStore:SetAsync('u_' .. tostring(userId), mail)
	end)
end

local function readListings(): { any }
	local ok, result = pcall(function()
		return listingStore:GetAsync('listings')
	end)
	if ok and type(result) == 'table' then
		return result
	end
	return {}
end

local function withListings(fn: (any) -> any?): any?
	local ok, result = pcall(function()
		return listingStore:UpdateAsync('listings', function(old)
			local list = if type(old) == 'table' then old else {}
			local fresh = {}
			local expired = {}
			local now = os.time()
			for _, item in list do
				if type(item) == 'table' then
					if now > (item.expires or 0) then
						table.insert(expired, item)
					else
						table.insert(fresh, item)
					end
				end
			end
			pruned = expired
			local replaced = fn(fresh)
			if replaced ~= nil then
				return replaced
			end
			return fresh
		end)
	end)
	if ok then
		return result
	end
	return nil
end

function Market.paySeller(sellerId: number, coins: number)
	if coins <= 0 then
		return
	end
	local player = Players:GetPlayerByUserId(sellerId)
	local state = if player then Data.get(player) else nil
	if player and state then
		state.coins += coins
		state.stats.marketSales += 1
		Game.addSeasonXp(state, Extras.season.xp.market)
		Game.sync(player)
		Game.toast(player, 'Market sale: +' .. Format.num(coins) .. ' coins', 'good')
	else
		local mail = loadMail(sellerId)
		mail.coins += coins
		saveMail(sellerId, mail)
	end
end

function Market.returnPet(sellerId: number, listing: any)
	local player = Players:GetPlayerByUserId(sellerId)
	local state = if player then Data.get(player) else nil
	if player and state then
		local status = Game.grantPet(state, listing.petId, listing.rarity, listing.mutation, listing.grow or 0, if listing.trait ~= nil then listing.trait else false)
		World.updateBase(player.UserId, state)
		Game.sync(player)
		if status == 'sold' then
			Game.toast(player, 'Base full: market pet sold for coins', 'info')
		else
			Game.toast(player, 'Market pet returned to your base', 'info')
		end
	else
		local mail = loadMail(sellerId)
		table.insert(mail.pets, { petId = listing.petId, rarity = listing.rarity, mutation = listing.mutation, trait = listing.trait, count = 1, grow = listing.grow or 0 })
		saveMail(sellerId, mail)
	end
end

local function creditPruned()
	local expired = pruned
	pruned = {}
	for _, item in expired do
		Market.returnPet(item.seller, item)
	end
end

function Market.collectMailbox(player: Player)
	local mail = loadMail(player.UserId)
	if mail.coins <= 0 and #mail.pets == 0 then
		return
	end
	local state = Data.get(player)
	if not state then
		return
	end
	state.coins += mail.coins
	for _, pet in mail.pets do
		Game.grantPet(state, pet.petId, pet.rarity, pet.mutation, pet.grow or 0, if pet.trait ~= nil then pet.trait else false)
	end
	saveMail(player.UserId, { coins = 0, pets = {} })
	World.updateBase(player.UserId, state)
	Game.sync(player)
	Game.toast(player, 'Collected your market mail', 'good')
end

function Market.browse(player: Player, page: any)
	local list = readListings()
	table.sort(list, function(a, b)
		return (a.id or 0) > (b.id or 0)
	end)
	local pages = math.max(1, math.ceil(#list / PAGE_SIZE))
	local current = math.clamp(math.floor(tonumber(page) or 1), 1, pages)
	local items = {}
	for i = (current - 1) * PAGE_SIZE + 1, math.min(#list, current * PAGE_SIZE) do
		local item = list[i]
		local petDef = Pets.byId[item.petId]
		table.insert(items, {
			id = item.id,
			petId = item.petId,
			name = if petDef then petDef.name else tostring(item.petId),
			rarity = item.rarity,
			mutation = item.mutation,
			grow = item.grow or 0,
			price = item.price,
			sellerName = item.sellerName or 'Player',
			mine = item.seller == player.UserId,
		})
	end
	local mail = loadMail(player.UserId)
	local own = {}
	for _, item in list do
		if item.seller == player.UserId then
			local petDef = Pets.byId[item.petId]
			table.insert(own, {
				id = item.id,
				petId = item.petId,
				name = if petDef then petDef.name else tostring(item.petId),
				rarity = item.rarity,
				mutation = item.mutation,
				grow = item.grow or 0,
				price = item.price,
			})
		end
	end
	if Game.remotes then
		Game.remotes.MarketSync:FireClient(player, {
			page = current,
			pages = pages,
			listings = items,
			own = own,
			mailCoins = mail.coins,
			mailPets = #mail.pets,
		})
	end
end

function Market.list(player: Player, key: any, price: any)
	if type(key) ~= 'string' then
		return
	end
	local state = Data.get(player)
	if not state then
		return
	end
	local priceN = math.floor(tonumber(price) or 0)
	if priceN < 10 or priceN > 1000000000 then
		Game.toast(player, 'Price must be at least 10 coins', 'warn')
		return
	end
	local target = nil
	for _, entry in state.pets do
		if (entry.petId .. '|' .. (entry.mutation or '')) == key then
			target = entry
		end
	end
	if not target then
		return
	end
	local list = readListings()
	local mine = 0
	for _, item in list do
		if item.seller == player.UserId then
			mine += 1
		end
	end
	if mine >= Extras.market.maxPerPlayer then
		Game.toast(player, 'You can list ' .. tostring(Extras.market.maxPerPlayer) .. ' pets at once', 'warn')
		return
	end
	local added = false
	pruned = {}
	local updated = withListings(function(fresh)
		if #fresh >= Extras.market.maxListings then
			return nil
		end
		table.insert(fresh, {
			id = os.time() * 1000 + math.random(1, 999),
			seller = player.UserId,
			sellerName = player.DisplayName,
			petId = target.petId,
			rarity = target.rarity,
			mutation = target.mutation,
			trait = target.trait,
			grow = target.grow or 0,
			price = priceN,
			expires = os.time() + Extras.market.hours * 3600,
		})
		added = true
		return nil
	end)
	if not updated then
		Game.toast(player, 'Market is busy, try again', 'warn')
		return
	end
	if not added then
		Game.toast(player, 'Market is full, try again soon', 'warn')
		creditPruned()
		return
	end
	target.count -= 1
	for i = #state.pets, 1, -1 do
		if state.pets[i].count <= 0 then
			table.remove(state.pets, i)
		end
	end
	World.updateBase(player.UserId, state)
	Game.sync(player)
	Game.toast(player, 'Listed for ' .. Format.num(priceN) .. ' coins', 'good')
	creditPruned()
	Market.browse(player, 1)
end

function Market.buy(player: Player, listingId: any)
	local id = tonumber(listingId)
	if not id then
		return
	end
	local state = Data.get(player)
	if not state then
		return
	end
	if Formula.penUsed(state) >= Formula.penCapacity(state) then
		Game.toast(player, 'Your base is full', 'warn')
		return
	end
	local found: any = nil
	pruned = {}
	local updated = withListings(function(fresh)
		found = nil
		for i, item in ipairs(fresh) do
			if item.id == id then
				found = item
				table.remove(fresh, i)
				break
			end
		end
		return nil
	end)
	if not updated then
		Game.toast(player, 'Market is busy, try again', 'warn')
		return
	end
	if not found then
		Game.toast(player, 'That listing is gone', 'warn')
		creditPruned()
		return
	end
	if found.seller == player.UserId then
		Game.toast(player, 'That is your own listing', 'warn')
		return
	end
	if state.coins < found.price then
		Game.toast(player, 'Not enough coins', 'warn')
		return
	end
	state.coins -= found.price
	Game.grantPet(state, found.petId, found.rarity, found.mutation, found.grow or 0, if found.trait ~= nil then found.trait else false)
	local net = math.floor(found.price * (1 - Extras.market.fee))
	Market.paySeller(found.seller, net)
	World.updateBase(player.UserId, state)
	Game.sync(player)
	local petDef = Pets.byId[found.petId]
	Game.toast(player, 'Bought ' .. (if petDef then petDef.name else found.petId) .. ' for ' .. Format.num(found.price) .. ' coins', 'good')
	creditPruned()
	Market.browse(player, 1)
end

function Market.cancel(player: Player, listingId: any)
	local id = tonumber(listingId)
	if not id then
		return
	end
	local found: any = nil
	pruned = {}
	local updated = withListings(function(fresh)
		found = nil
		for i, item in ipairs(fresh) do
			if item.id == id and item.seller == player.UserId then
				found = item
				table.remove(fresh, i)
				break
			end
		end
		return nil
	end)
	if not updated then
		return
	end
	if not found then
		Game.toast(player, 'Listing not found', 'warn')
		creditPruned()
		return
	end
	Market.returnPet(found.seller, found)
	Game.toast(player, 'Listing cancelled', 'info')
	creditPruned()
	Market.browse(player, 1)
end

function Market.handle(player: Player, action: any, a: any, b: any)
	if type(action) ~= 'string' then
		return
	end
	if action == 'browse' then
		Market.browse(player, a)
	elseif action == 'collect' then
		Market.collectMailbox(player)
		Market.browse(player, 1)
	elseif action == 'list' then
		Market.list(player, a, b)
	elseif action == 'buy' then
		Market.buy(player, a)
	elseif action == 'cancel' then
		Market.cancel(player, a)
	end
end

function Market.start()
	task.spawn(function()
		while true do
			task.wait(300)
			pruned = {}
			withListings(function(_fresh)
				return nil
			end)
			creditPruned()
		end
	end)
end

return Market
