--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Remotes = {}

local LIST = {
	'LaunchRequest',
	'LaunchResult',
	'LaunchBroadcast',
	'HatchChoice',
	'HatchResult',
	'PetAction',
	'TradeAction',
	'TradeSync',
	'MarketAction',
	'MarketSync',
	'MetaAction',
	'GuildSync',
	'UpgradeRequest',
	'PartRequest',
	'OverclockRequest',
	'OverclockResult',
	'ClaimRequest',
	'VisitRequest',
	'LikeRequest',
	'StateSync',
	'EventSync',
	'LeaderboardSync',
	'Announce',
	'Toast',
	'SettingsRequest',
}

function Remotes.init(): { [string]: any }
	local existing = ReplicatedStorage:FindFirstChild('Remotes')
	local folder: Instance
	if existing then
		folder = existing
	else
		local created = Instance.new('Folder')
		created.Name = 'Remotes'
		created.Parent = ReplicatedStorage
		folder = created
	end
	local remotes: { [string]: any } = {}
	for _, name in LIST do
		local remote = folder:FindFirstChild(name)
		if not remote then
			local created = Instance.new('RemoteEvent')
			created.Name = name
			created.Parent = folder
			remote = created
		end
		remotes[name] = remote
	end
	return remotes
end

return Remotes
