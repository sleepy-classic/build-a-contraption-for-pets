--!strict

local World = {
	baseSpacing = 400,
	baseHeight = 420,
	islandSize = 150,
	launcherPos = Vector3.new(-40, 8, 0),
	catcherPos = Vector3.new(38, 8, 0),
	penCenter = Vector3.new(32, 0, 30),
	penSize = 32,
	spawnPos = Vector3.new(-6, 4, 40),
	pedestalPositions = { Vector3.new(-44, 0, 40), Vector3.new(-30, 0, 42), Vector3.new(-16, 0, 40) },
	skyBoardPos = Vector3.new(-54, 4, 34),
	padCount = 8,
	padStartX = -25.2,
	padSpacing = 7.2,
	padZ = 3.2,
	launcherMouth = Vector3.new(-33, 10.5, 0),
	catcherMouth = Vector3.new(31, 9.5, 0),
}

function World.padPos(pad: number): Vector3
	local z = if pad % 2 == 0 then World.padZ else -World.padZ
	return Vector3.new(World.padStartX + (pad - 1) * World.padSpacing, 3.2, z)
end

function World.baseOrigin(slot: number): Vector3
	local col = (slot - 1) % 6
	local row = math.floor((slot - 1) / 6)
	return Vector3.new(col * World.baseSpacing - 800, World.baseHeight + row * 70, row * World.baseSpacing)
end

return World
