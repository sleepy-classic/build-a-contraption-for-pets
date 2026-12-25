--!strict

local MarketplaceService = game:GetService('MarketplaceService')
local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local ShopConfig = require(Config:WaitForChild('Shop'))

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)

local Shop = {}

function Shop.refreshPasses(player: Player)
	local state = Data.get(player)
	if not state then
		return
	end
	local owned: { [string]: boolean } = {}
	for _, pass in ShopConfig.passes do
		if pass.gamePassId and pass.gamePassId > 0 then
			local ok, result = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.gamePassId)
			end)
			if ok and result then
				owned[pass.id] = true
			end
		end
	end
	state.passes = owned
	if Data.get(player) == state then
		Game.sync(player)
	end
end

function Shop.grantProduct(state: any, def: any)
	local now = os.time()
	local boosts = state.boosts
	local kind = def.kind
	if kind == 'coins' then
		state.coins += def.coins or 0
	elseif kind == 'personalGolden' then
		boosts.goldenUntil = math.max(boosts.goldenUntil or 0, now) + (def.minutes or 5) * 60
	elseif kind == 'boostLuck' then
		boosts.luckUntil = math.max(boosts.luckUntil or 0, now) + (def.minutes or 30) * 60
	elseif kind == 'boostCoins' then
		boosts.coinsUntil = math.max(boosts.coinsUntil or 0, now) + (def.minutes or 60) * 60
	elseif kind == 'bundleStarter' then
		state.coins += 5000
		boosts.luckUntil = math.max(boosts.luckUntil or 0, now) + 1800
		state.luckyBalls = math.min(Formula.luckyCap(state), state.luckyBalls + 2)
	elseif kind == 'bundleSky' then
		state.coins += 20000
		boosts.coinsUntil = math.max(boosts.coinsUntil or 0, now) + 3600
		boosts.goldenUntil = math.max(boosts.goldenUntil or 0, now) + 300
		state.luckyBalls = math.min(Formula.luckyCap(state), state.luckyBalls + 3)
	end
end

function Shop.processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local state = Data.get(player)
	if not state then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	state.receipts = state.receipts or {}
	if state.receipts[receipt.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local def = nil
	for _, product in ShopConfig.products do
		if product.productId == receipt.ProductId and product.productId > 0 then
			def = product
			break
		end
	end
	if not def then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Shop.grantProduct(state, def)
	state.receipts[receipt.PurchaseId] = true
	local saved = Data.save(player)
	if not saved then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Game.toast(player, def.name .. ' delivered!', 'good')
	Game.sync(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Shop.redeemCode(player: Player, code: string): boolean
	local state = Data.get(player)
	if not state then
		return false
	end
	local cleaned = string.gsub(code, '%s', '')
	local key = string.upper(cleaned)
	if #key == 0 then
		return true
	end
	local def = ShopConfig.codes[key]
	if not def then
		Game.toast(player, 'That code is not real', 'warn')
		return true
	end
	if state.codesRedeemed[key] then
		Game.toast(player, 'You already used that code')
		return true
	end
	state.codesRedeemed[key] = true
	if def.coins then
		state.coins += def.coins
	end
	if def.luckyBalls then
		state.luckyBalls = math.min(Formula.luckyCap(state), state.luckyBalls + def.luckyBalls)
	end
	Game.toast(player, key .. ' redeemed! +' .. Format.num(def.coins or 0) .. ' coins', 'good')
	Game.sync(player)
	return true
end

return Shop
