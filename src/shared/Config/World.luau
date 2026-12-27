--!strict

local World = {
	baseSpacing = 460,
	baseHeight = 420,
	islandSize = 320,
	launcherPos = Vector3.new(-64, 8, 0),
	catcherPos = Vector3.new(56, 8, 0),
	penCenter = Vector3.new(62, 0, 50),
	penSize = 36,
	spawnPos = Vector3.new(-8, 4, 42),
	pedestalPositions = { Vector3.new(-52, 0, 36), Vector3.new(-38, 0, 38), Vector3.new(-24, 0, 36) },
	skyBoardPos = Vector3.new(-68, 4, 42),
	padCount = 8,
	padStartX = -40,
	padSpacing = 10,
	padZ = 3.2,
	launcherMouth = Vector3.new(-57, 10.5, 0),
	catcherMouth = Vector3.new(49, 9.5, 0),
}

function World.padPos(pad: number): Vector3
	return Vector3.new(World.padStartX + (pad - 1) * World.padSpacing, 3.2, 0)
end

function World.baseOrigin(slot: number): Vector3
	local col = (slot - 1) % 6
	local row = math.floor((slot - 1) / 6)
	return Vector3.new(col * World.baseSpacing - 800, World.baseHeight + row * 70, row * World.baseSpacing)
end

return World
