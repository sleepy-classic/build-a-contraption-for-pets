--!strict

local DataStoreService = game:GetService('DataStoreService')

local Data = {}

local STORE_NAME = 'UserData_v1'
local SCHEMA_VERSION = 1
local LOCK_TTL = 90

local store = DataStoreService:GetDataStore(STORE_NAME)

local jobId = game.JobId
if jobId == '' then
	jobId = 'studio-' .. tostring(math.random(100000, 999999))
end

local sessions: { [number]: any } = {}

local function defaultState(): any
	return {
		version = SCHEMA_VERSION,
		coins = 600,
		gears = 0,
		pets = {},
		index = {},
		launcher = { tier = 1, luckLvl = 1, speedLvl = 1, valueLvl = 1 },
		parts = {
			{ id = 'domino', pad = 1, level = 1 },
			{ id = 'trampoline', pad = 2, level = 1 },
		},
		unlockedTiers = { [1] = true },
		passes = {},
		penLvl = 1,
		baseLevel = 1,
		offlineLvl = 0,
		multiLvl = 0,
		buildings = { feeder = 0, mint = 0, shrine = 0, well = 0 },
		decor = { owned = {}, slots = {}, pos = {} },
		ascension = 0,
		deck = 0,
		essence = 0,
		season = { id = 0, xp = 0, claimed = {}, premium = false },
		expeditions = { active = {} },
		luckyBalls = 1,
		luckyAt = os.time(),
		codesRedeemed = {},
		receipts = {},
		boosts = { luckUntil = 0, coinsUntil = 0, goldenUntil = 0, speedUntil = 0, mutationUntil = 0 },
		flags = {
			tutorialDone = false,
			likes = 0,
			liked = false,
			luckyReady = false,
			lastDaily = '',
			streak = 0,
			skin = '',
			quests = nil,
			likedBases = {},
			indexClaimed = {},
			indexLuck = 0,
			companion = { petId = '', mutation = '' },
			lastSeen = os.time(),
			lastWheel = '',
			achClaimed = {},
			guild = '',
			guildBonus = 0,
			offlineOffer = 0,
			themes = {},
			contracts = nil,
			offlineDigest = nil,
			gauntletEnd = 0,
			lastGauntlet = 0,
			affinityAt = os.time(),
			gifts = {},
			guestbook = {},
			visitStreak = 0,
			lastVisit = '',
			likeMilestone = 0,
			dailyChest = '',
			lastCafe = '',
			lastToybox = '',
			lastSupply = 0,
			lastParade = 0,
			lastMeteor = 0,
			lastLuckyCat = 0,
			paradeUntil = 0,
			meteorUntil = 0,
			hatchLog = {},
			landmarks = {},
			abilityAt = 0,
		},
		stats = {
			launches = 0,
			overclocks = 0,
			petsCaught = 0,
			pity = 0,
			rarePlus = 0,
			epicPlus = 0,
			mutated = 0,
			upgrades = 0,
			partsPlaced = 0,
			eventLaunches = 0,
			visits = 0,
			bestRarity = 0,
			trades = 0,
			marketSales = 0,
			fusions = 0,
			feeds = 0,
			wheelSpins = 0,
			wildCaught = 0,
			crits = 0,
			evolutions = 0,
			comboBest = 0,
			sold = 0,
			gauntletBest = 0,
			gauntletRuns = 0,
			baseUpgrades = 0,
			chests = 0,
			cafes = 0,
			toyboxes = 0,
			supplies = 0,
			parades = 0,
			meteors = 0,
			luckyCats = 0,
			hatches = 0,
			expeditions = 0,
		},
		settings = { reduceMotion = false, music = true, sound = true, lowFx = false, shake = true, uiScale = 1, textScale = 1, colorblind = false, holdConfirm = false, musicVolume = 0.6, autoSellDupes = false, autoFeed = false, autoDaily = false },
	}
end

local function isMap(t: any): boolean
	return type(t) == 'table' and #t == 0
end

local function reconcile(saved: any, template: any): any
	for key, value in template do
		if saved[key] == nil then
			if type(value) == 'table' then
				if isMap(value) then
					saved[key] = reconcile({}, value)
				else
					saved[key] = {}
				end
			else
				saved[key] = value
			end
		elseif type(value) == 'table' and type(saved[key]) == 'table' and isMap(value) then
			reconcile(saved[key], value)
		end
	end
	return saved
end

local function loadState(userId: number): (any, boolean)
	local key = 'u_' .. tostring(userId)
	for attempt = 1, 4 do
		local success, result = pcall(function()
			return store:UpdateAsync(key, function(old)
				old = old or {}
				if old.lock and old.lock.jobId ~= jobId and (os.time() - (old.lock.at or 0)) < LOCK_TTL then
					return nil
				end
				local merged = reconcile(old, defaultState())
				merged.version = SCHEMA_VERSION
				merged.lock = { jobId = jobId, at = os.time() }
				merged.lastUpdated = os.time()
				return merged
			end)
		end)
		if success and type(result) == 'table' then
			if result.lock and result.lock.jobId == jobId then
				result.lock = nil
				return result, true
			end
		elseif not success then
			warn('[Data] load failed for ' .. key .. ': ' .. tostring(result))
		end
		task.wait(0.4 * attempt)
	end
	return reconcile({}, defaultState()), false
end

local function saveState(userId: number, state: any, persist: boolean): boolean
	if not persist then
		return false
	end
	local key = 'u_' .. tostring(userId)
	local snapshot = table.clone(state)
	snapshot.lock = { jobId = jobId, at = os.time() }
	snapshot.lastUpdated = os.time()
	local success, err = pcall(function()
		store:UpdateAsync(key, function(old)
			if old and old.lock and old.lock.jobId ~= jobId and (os.time() - (old.lock.at or 0)) < LOCK_TTL then
				return nil
			end
			return snapshot
		end)
	end)
	if not success then
		warn('[Data] save failed for ' .. key .. ': ' .. tostring(err))
	end
	return success
end

function Data.load(player: Player): any
	local state, persist = loadState(player.UserId)
	sessions[player.UserId] = {
		state = state,
		persist = persist,
		joinAt = os.time(),
		nextLaunchAt = 0,
		lastLaunchAt = 0,
		friends = 0,
		group = false,
		premium = player.MembershipType == Enum.MembershipType.Premium,
		windowStart = 0,
		windowCount = 0,
		playtimeClaimed = {},
	}
	if not persist then
		print('[Data] ' .. player.Name .. ' is playing without persistence this session')
	end
	return state
end

function Data.get(player: Player): any
	local session = sessions[player.UserId]
	return session and session.state
end

function Data.session(player: Player): any
	return sessions[player.UserId]
end

function Data.save(player: Player): boolean
	local session = sessions[player.UserId]
	if not session then
		return false
	end
	return saveState(player.UserId, session.state, session.persist)
end

function Data.release(player: Player)
	local session = sessions[player.UserId]
	if session then
		saveState(player.UserId, session.state, session.persist)
		sessions[player.UserId] = nil
	end
end

function Data.saveAll()
	local saved = 0
	for userId, session in sessions do
		if saveState(userId, session.state, session.persist) then
			saved += 1
		end
	end
	return saved
end

return Data
