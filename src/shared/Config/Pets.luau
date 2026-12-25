--!strict

export type PetDef = {
	id: string,
	name: string,
	rarity: string,
	tier: number,
	desc: string,
}

local tierNames = { 'Cardboard Coaster', 'Toy Tower', 'Neon Arcade', 'Lab Reactor', 'Cosmic Loop' }

local tierPools = {
	{
		{ 'Cardboard Cub', 'Common', 'Built from a moving box and big dreams.' },
		{ 'Paper Pup', 'Common', 'Folds itself into your pocket when it is tired.' },
		{ 'Box Bunny', 'Common', 'Faster than it looks, which is not saying much.' },
		{ 'Wind-Up Worm', 'Common', 'Needs a twist every eleven seconds.' },
		{ 'Sock Snake', 'Common', 'Lost its twin in the dryer years ago.' },
		{ 'Tape Turtle', 'Common', 'Held together by three rolls of duct tape.' },
		{ 'Folded Fox', 'Common', 'Clever, but creased.' },
		{ 'Pencil Penguin', 'Uncommon', 'Draws its own ice floe.' },
		{ 'Crayon Crab', 'Uncommon', 'Snips the red ones first.' },
		{ 'Glue-Stick Gecko', 'Uncommon', 'Sticks to the ceiling and the rules.' },
		{ 'Staple Sparrow', 'Uncommon', 'Built at the office, free on weekends.' },
		{ 'Marble Mouse', 'Uncommon', 'Rolls home in a paper tube.' },
		{ 'Paperclip Pony', 'Rare', 'Holds your homework and your heart.' },
		{ 'Origami Owl', 'Rare', 'Sees everything. Says who a lot.' },
		{ 'Pop-Up Porcupine', 'Rare', 'Opens every birthday card early.' },
		{ 'Jack-in-the-Box Jaguar', 'Epic', 'Counts to three, then forgets to stop.' },
		{ 'Wind-Up Whale', 'Epic', 'The biggest toy in the toybox sea.' },
		{ 'Puppet Phoenix', 'Legendary', 'Rises from the craft bin, slightly singed.' },
		{ 'Cardboard Colossus', 'Mythic', 'The whole basement, finally awake.' },
		{ 'The First Sketch', 'Secret', 'The very first idea that started the workshop.' },
	},
	{
		{ 'Plush Piglet', 'Common', 'Squeaks when squeezed, hugs when not.' },
		{ 'Plush Puppy', 'Common', 'Soft ears, softer paws.' },
		{ 'Patch Bear', 'Common', 'Thirty-one patches, one loyal friend.' },
		{ 'Blocky Bunny', 'Common', 'Assembled from four bricks and faith.' },
		{ 'Bolt Bot', 'Common', 'A few screws loose, in the best way.' },
		{ 'Felt Frog', 'Common', 'Hops better than it lands.' },
		{ 'Button Beetle', 'Common', 'Counts buttons to fall asleep.' },
		{ 'Zipper Zebra', 'Uncommon', 'Unzips a little surprise every time.' },
		{ 'Tin Toucan', 'Uncommon', 'Rattles a tune from the toy box.' },
		{ 'Gear Giraffe', 'Uncommon', 'Winds up its own neck.' },
		{ 'Stitch Squirrel', 'Uncommon', 'Stashes nuts in your sock drawer.' },
		{ 'Pogo Penguin', 'Uncommon', 'Bounces instead of walking.' },
		{ 'Spring Sheep', 'Rare', 'Boings before it bleats.' },
		{ 'Toy Soldier Snail', 'Rare', 'Marching at a snail pace.' },
		{ 'Robo Rooster', 'Rare', 'Crows at exactly the wrong hour.' },
		{ 'Battering Ram Bot', 'Epic', 'Opens doors the fun way.' },
		{ 'Plush Dragon', 'Epic', 'A stuffed dragon that believes.' },
		{ 'Clockwork Kraken', 'Legendary', 'Winds up eight tentacles and one plan.' },
		{ 'Toybox Titan', 'Mythic', 'Every toy you ever lost lives inside.' },
		{ 'Forever-Friend', 'Secret', 'Never outgrown. Never put away.' },
	},
	{
		{ 'Glow Guppy', 'Common', 'Lights up when it gets excited.' },
		{ 'Pixel Pigeon', 'Common', 'Flaps at eight bits per second.' },
		{ 'Blob Bun', 'Common', 'A jelly bun that wobbles to the beat.' },
		{ 'Neon Newt', 'Common', 'Swims in the reflection of the screen.' },
		{ 'Bit Bat', 'Common', 'Hangs from the speakers.' },
		{ 'Glow Grub', 'Common', 'Turns any dark room into a nightlight.' },
		{ 'Arcade Ant', 'Common', 'Marches to a chiptune.' },
		{ 'Pixel Puffin', 'Uncommon', 'Loads its own fish.' },
		{ 'Jelly Jellyfish', 'Uncommon', 'A wobbling handful of static.' },
		{ 'Laser Lizard', 'Uncommon', 'Draws straight lines with its tail.' },
		{ 'Glitch Gecko', 'Uncommon', 'Teleports half a stud, mostly on purpose.' },
		{ 'High-Score Hamster', 'Uncommon', 'Runs the leaderboard wheel.' },
		{ 'Plasma Panda', 'Rare', 'Hugs at the speed of light.' },
		{ 'Synth Seahorse', 'Rare', 'Plays a tiny synth chord in your ear.' },
		{ 'Jelly Jackal', 'Rare', 'Laughs in a wobble.' },
		{ 'Hologram Hippo', 'Epic', 'Projects itself slightly larger than life.' },
		{ 'Neon Narwhal', 'Epic', 'The unicorn of the arcade sea.' },
		{ 'RGB Raptor', 'Legendary', 'Every color, every frame, no mercy.' },
		{ 'Ultra Sprite', 'Mythic', 'The final boss of glow-in-the-dark.' },
		{ 'The Last High Score', 'Secret', 'Somebody beat it. Nobody knows how.' },
	},
	{
		{ 'Test-Tube Tadpole', 'Common', 'Mostly water, entirely cheerful.' },
		{ 'Slime Sprout', 'Common', 'Grows a new blob every Tuesday.' },
		{ 'Beaker Bug', 'Common', 'Bubbles when surprised.' },
		{ 'Micro Bot', 'Common', 'Sweeps the lab floor for science.' },
		{ 'Dropper Dodo', 'Common', 'Drips a trail wherever it goes.' },
		{ 'Flask Fly', 'Common', 'Zips from beaker to beaker.' },
		{ 'Specimen Snail', 'Common', 'Slowest experiment in the building.' },
		{ 'Petri Possum', 'Uncommon', 'Plays dead until the lab is empty.' },
		{ 'Bunsen Butterfly', 'Uncommon', 'Warms its wings on the flame.' },
		{ 'Slime Squirrel', 'Uncommon', 'Collects glowing acorns.' },
		{ 'Servo Spider', 'Uncommon', 'A tiny robot that fixes your fuse box.' },
		{ 'Nanite Nautilus', 'Uncommon', 'Smaller than the shell it built.' },
		{ 'Clone Corgi', 'Rare', 'Twelve of them. All think they are the original.' },
		{ 'Liquid Lynx', 'Rare', 'Pours softly, pounces hard.' },
		{ 'Isotope Iguana', 'Rare', 'Slightly warmer than the ambient lab.' },
		{ 'Slime Serpent', 'Epic', 'A whole tube of slime with an appetite.' },
		{ 'Droid Dragonfly', 'Epic', 'Scans, identifies, zooms.' },
		{ 'Quantum Quokka', 'Legendary', 'In two places at once, both happy.' },
		{ 'Reactor Rex', 'Mythic', 'The containment unit is mostly decorative.' },
		{ 'Critical Mass Kitty', 'Secret', 'The experiment that could not be stopped.' },
	},
	{
		{ 'Moon Moth', 'Common', 'Circles every light in the sky.' },
		{ 'Star Snail', 'Common', 'Carries a galaxy on its shell.' },
		{ 'Orbit Otter', 'Common', 'Floats wherever gravity is not looking.' },
		{ 'Nebula Newt', 'Common', 'Glows like a tiny nebula on purpose.' },
		{ 'Meteor Mouse', 'Common', 'Leaves a sparkle trail across the floor.' },
		{ 'Saturn Sparrow', 'Common', 'Nests in the ring.' },
		{ 'Gravity Goat', 'Common', 'Pulls you in, gently.' },
		{ 'Asteroid Axolotl', 'Uncommon', 'Regrows its whole orbit.' },
		{ 'Eclipse Egret', 'Uncommon', 'Only shows up when the light goes out.' },
		{ 'Solar Salamander', 'Uncommon', 'Warms up the whole sky.' },
		{ 'Galaxy Gecko', 'Uncommon', 'Sticks to the space station walls.' },
		{ 'Cosmic Crab', 'Uncommon', 'Picks up space dust with a crabby grin.' },
		{ 'Black Hole Bunny', 'Rare', 'Ate a sock. Might be a galaxy.' },
		{ 'Pulsar Pony', 'Rare', 'Gallops at regular intervals. Very regular.' },
		{ 'Quasar Quail', 'Rare', 'Shines louder than it chirps.' },
		{ 'Supernova Snake', 'Epic', 'Goes out with a bang. Shows up again.' },
		{ 'Universe Urchin', 'Epic', 'Scatters star spines across the sky.' },
		{ 'Galactic Gryphon', 'Legendary', 'Guardian of the loop.' },
		{ 'Void Leviathan', 'Mythic', 'Swallows a whole constellation at lunch.' },
		{ 'Big Bang Bunny', 'Secret', 'The very first pet that ever existed.' },
	},
}

local all: { PetDef } = {}
local byId: { [string]: PetDef } = {}
local byRarity: { [string]: { PetDef } } = {}
local tierCounts: { number } = {}

for tierIndex, pool in tierPools do
	local raritySeen: { [string]: number } = {}
	for petIndex, entry in pool do
		local id = string.format('%d_%02d', tierIndex, petIndex)
		local def: PetDef = { id = id, name = entry[1], rarity = entry[2], tier = tierIndex, desc = entry[3] }
		table.insert(all, def)
		byId[id] = def
		byRarity[entry[2]] = byRarity[entry[2]] or {}
		table.insert(byRarity[entry[2]], def)
		raritySeen[entry[2]] = (raritySeen[entry[2]] or 0) + 1
	end
	for _, rarity in { 'Common', 'Uncommon', 'Rare', 'Epic', 'Legendary', 'Mythic', 'Secret' } do
		assert((raritySeen[rarity] or 0) > 0, 'tier missing rarity ' .. rarity)
	end
	assert(#pool == 20, 'tier must have 20 pets')
	tierCounts[tierIndex] = #pool
end

assert(#all == 100, 'pet count must be 100')

return table.freeze({
	all = table.freeze(all),
	byId = table.freeze(byId),
	byRarity = table.freeze(byRarity),
	tierNames = table.freeze(tierNames),
	tierCounts = table.freeze(tierCounts),
	tierPools = table.freeze(tierPools),
})
