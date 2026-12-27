--!strict

local Config = script.Parent.Config
local Pets = require(Config.Pets)
local Rarities = require(Config.Rarities)
local Mutations = require(Config.Mutations)
local PixelArt = require(script.Parent.PixelArt)

local PetFactory = {}

local tierPalettes = {
	{ Color3.fromRGB(214, 170, 112), Color3.fromRGB(247, 232, 204), Color3.fromRGB(150, 102, 64) },
	{ Color3.fromRGB(255, 130, 170), Color3.fromRGB(160, 210, 255), Color3.fromRGB(250, 220, 120) },
	{ Color3.fromRGB(255, 90, 220), Color3.fromRGB(80, 240, 255), Color3.fromRGB(150, 130, 255) },
	{ Color3.fromRGB(120, 230, 160), Color3.fromRGB(200, 240, 255), Color3.fromRGB(230, 200, 255) },
	{ Color3.fromRGB(120, 150, 255), Color3.fromRGB(255, 200, 240), Color3.fromRGB(255, 240, 180) },
}

type Spec = { boxes: { any }, joints: { [string]: { number } }, headTop: number, headY: number, wingY: number }

local function v3(t: { number }): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

local function jointPivot(spec: Spec, joint: string, cell: number): Vector3
	local jt = spec.joints[joint]
	if jt then
		return v3(jt) * cell
	end
	return Vector3.new(0, spec.headY * cell, -cell)
end

local function quadruped(kind: string): Spec
	local boxes: { any } = {
		{ x = 0, y = 2.2, z = 0.6, w = 3.2, h = 2.4, d = 4.2, role = 'B' },
		{ x = 0, y = 2.4, z = -1.55, w = 2.2, h = 1.4, d = 0.2, role = 'W' },
		{ x = 0, y = 4.6, z = -1.8, w = 3.4, h = 2.8, d = 2.6, role = 'B', joint = 'head' },
		{ x = 0, y = 4.7, z = -3.35, w = 1.6, h = 1.1, d = 0.8, role = 'W', joint = 'head' },
		{ x = 0, y = 5.35, z = -3.8, w = 0.6, h = 0.5, d = 0.3, role = 'D', joint = 'head' },
		{ x = -0.95, y = 6.1, z = -3.15, w = 0.6, h = 0.7, d = 0.25, role = 'E', joint = 'head' },
		{ x = 0.95, y = 6.1, z = -3.15, w = 0.6, h = 0.7, d = 0.25, role = 'E', joint = 'head' },
		{ x = -1.45, y = 5.2, z = -3.05, w = 0.4, h = 0.4, d = 0.15, role = 'P', joint = 'head' },
		{ x = 1.45, y = 5.2, z = -3.05, w = 0.4, h = 0.4, d = 0.15, role = 'P', joint = 'head' },
		{ x = -1.05, y = 0, z = -1.2, w = 0.9, h = 2.2, d = 0.9, role = 'B', joint = 'legFL' },
		{ x = 1.05, y = 0, z = -1.2, w = 0.9, h = 2.2, d = 0.9, role = 'B', joint = 'legFR' },
		{ x = -1.05, y = 0, z = 1.8, w = 0.9, h = 2.2, d = 0.9, role = 'B', joint = 'legBL' },
		{ x = 1.05, y = 0, z = 1.8, w = 0.9, h = 2.2, d = 0.9, role = 'B', joint = 'legBR' },
	}
	local joints: { [string]: { number } } = {
		head = { 0, 5.0, -1.2 },
		legFL = { -1.05, 2.2, -1.2 },
		legFR = { 1.05, 2.2, -1.2 },
		legBL = { -1.05, 2.2, 1.8 },
		legBR = { 1.05, 2.2, 1.8 },
	}
	local headTop = 7.4
	if kind == 'cat' then
		table.insert(boxes, { x = -1.1, y = 7.4, z = -1.6, w = 0.9, h = 1.2, d = 0.8, role = 'A', joint = 'earL' })
		table.insert(boxes, { x = 1.1, y = 7.4, z = -1.6, w = 0.9, h = 1.2, d = 0.8, role = 'A', joint = 'earR' })
		table.insert(boxes, { x = 0, y = 3.2, z = 3.1, w = 0.8, h = 0.8, d = 1.2, role = 'A', joint = 'tail' })
		table.insert(boxes, { x = 0, y = 3.8, z = 3.8, w = 0.8, h = 1.2, d = 0.6, role = 'A', joint = 'tail' })
		joints.earL = { -1.1, 7.4, -1.6 }
		joints.earR = { 1.1, 7.4, -1.6 }
		joints.tail = { 0, 3.4, 2.8 }
	elseif kind == 'dog' then
		table.insert(boxes, { x = -1.85, y = 5.6, z = -1.6, w = 0.55, h = 1.7, d = 1.0, role = 'A', joint = 'earL' })
		table.insert(boxes, { x = 1.85, y = 5.6, z = -1.6, w = 0.55, h = 1.7, d = 1.0, role = 'A', joint = 'earR' })
		table.insert(boxes, { x = 0, y = 4.0, z = 3.0, w = 0.7, h = 0.7, d = 1.4, role = 'A', joint = 'tail' })
		table.insert(boxes, { x = 0, y = 4.8, z = 3.4, w = 0.7, h = 1.0, d = 0.6, role = 'A', joint = 'tail' })
		joints.earL = { -1.85, 6.8, -1.6 }
		joints.earR = { 1.85, 6.8, -1.6 }
		joints.tail = { 0, 4.2, 2.6 }
	elseif kind == 'bunny' then
		table.insert(boxes, { x = -0.85, y = 7.4, z = -1.7, w = 0.8, h = 2.4, d = 0.7, role = 'A', joint = 'earL' })
		table.insert(boxes, { x = 0.85, y = 7.4, z = -1.7, w = 0.8, h = 2.4, d = 0.7, role = 'A', joint = 'earR' })
		table.insert(boxes, { x = 0, y = 3.0, z = 3.0, w = 1.0, h = 1.0, d = 1.0, role = 'W', joint = 'tail' })
		joints.earL = { -0.85, 7.4, -1.7 }
		joints.earR = { 0.85, 7.4, -1.7 }
		joints.tail = { 0, 3.2, 2.6 }
		headTop = 9.8
	else
		table.insert(boxes, { x = -1.25, y = 7.2, z = -1.8, w = 1.0, h = 1.0, d = 0.9, role = 'A', joint = 'earL' })
		table.insert(boxes, { x = 1.25, y = 7.2, z = -1.8, w = 1.0, h = 1.0, d = 0.9, role = 'A', joint = 'earR' })
		table.insert(boxes, { x = 0, y = 2.9, z = 2.9, w = 0.9, h = 0.9, d = 0.7, role = 'A', joint = 'tail' })
		joints.earL = { -1.25, 7.4, -1.8 }
		joints.earR = { 1.25, 7.4, -1.8 }
		joints.tail = { 0, 3.2, 2.6 }
	end
	return { boxes = boxes, joints = joints, headTop = headTop, headY = 6.0, wingY = 3.4 }
end

local function sheep(): Spec
	return {
		boxes = {
			{ x = 0, y = 2.2, z = 0.6, w = 3.2, h = 2.4, d = 4.2, role = 'B' },
			{ x = 0, y = 3.0, z = 0.6, w = 4.0, h = 1.8, d = 4.8, role = 'W' },
			{ x = -1.6, y = 3.2, z = -0.4, w = 1.1, h = 1.3, d = 1.3, role = 'W' },
			{ x = 1.6, y = 3.2, z = -0.4, w = 1.1, h = 1.3, d = 1.3, role = 'W' },
			{ x = -1.6, y = 3.2, z = 1.6, w = 1.1, h = 1.3, d = 1.3, role = 'W' },
			{ x = 1.6, y = 3.2, z = 1.6, w = 1.1, h = 1.3, d = 1.3, role = 'W' },
			{ x = 0, y = 4.6, z = -1.8, w = 3.2, h = 2.6, d = 2.4, role = 'B', joint = 'head' },
			{ x = 0, y = 4.6, z = -3.2, w = 1.5, h = 1.0, d = 0.7, role = 'W', joint = 'head' },
			{ x = -0.9, y = 5.9, z = -3.0, w = 0.55, h = 0.65, d = 0.25, role = 'E', joint = 'head' },
			{ x = 0.9, y = 5.9, z = -3.0, w = 0.55, h = 0.65, d = 0.25, role = 'E', joint = 'head' },
			{ x = -1.75, y = 5.5, z = -1.7, w = 0.8, h = 0.6, d = 0.8, role = 'A', joint = 'earL' },
			{ x = 1.75, y = 5.5, z = -1.7, w = 0.8, h = 0.6, d = 0.8, role = 'A', joint = 'earR' },
			{ x = 0, y = 4.3, z = 2.9, w = 1.0, h = 1.0, d = 1.0, role = 'W', joint = 'tail' },
			{ x = -1.05, y = 0, z = -1.2, w = 0.9, h = 2.2, d = 0.9, role = 'B', joint = 'legFL' },
			{ x = 1.05, y = 0, z = -1.2, w = 0.9, h = 2.2, d = 0.9, role = 'B', joint = 'legFR' },
			{ x = -1.05, y = 0, z = 1.8, w = 0.9, h = 2.2, d = 0.9, role = 'B', joint = 'legBL' },
			{ x = 1.05, y = 0, z = 1.8, w = 0.9, h = 2.2, d = 0.9, role = 'B', joint = 'legBR' },
		},
		joints = {
			head = { 0, 4.8, -1.2 },
			earL = { -1.75, 5.8, -1.7 },
			earR = { 1.75, 5.8, -1.7 },
			tail = { 0, 4.4, 2.4 },
			legFL = { -1.05, 2.2, -1.2 },
			legFR = { 1.05, 2.2, -1.2 },
			legBL = { -1.05, 2.2, 1.8 },
			legBR = { 1.05, 2.2, 1.8 },
		},
		headTop = 7.6,
		headY = 5.8,
		wingY = 3.4,
	}
end

local function lizard(): Spec
	return {
		boxes = {
			{ x = 0, y = 1.6, z = 0.6, w = 3.0, h = 1.8, d = 4.4, role = 'B' },
			{ x = 0, y = 1.6, z = -1.4, w = 2.4, h = 1.4, d = 1.6, role = 'B', joint = 'head' },
			{ x = 0, y = 2.4, z = -2.4, w = 1.4, h = 0.8, d = 0.8, role = 'W', joint = 'head' },
			{ x = -0.8, y = 2.6, z = -1.8, w = 0.5, h = 0.55, d = 0.25, role = 'E', joint = 'head' },
			{ x = 0.8, y = 2.6, z = -1.8, w = 0.5, h = 0.55, d = 0.25, role = 'E', joint = 'head' },
			{ x = 0, y = 3.0, z = -1.4, w = 0.5, h = 0.9, d = 1.2, role = 'A', joint = 'head' },
			{ x = 0, y = 1.4, z = 3.0, w = 1.4, h = 1.0, d = 1.4, role = 'A', joint = 'tail' },
			{ x = 0, y = 1.1, z = 4.2, w = 0.9, h = 0.7, d = 1.4, role = 'A', joint = 'tail' },
			{ x = -1.7, y = 0.8, z = -1.0, w = 0.8, h = 0.9, d = 1.4, role = 'B', joint = 'legFL' },
			{ x = 1.7, y = 0.8, z = -1.0, w = 0.8, h = 0.9, d = 1.4, role = 'B', joint = 'legFR' },
			{ x = -1.7, y = 0.8, z = 1.8, w = 0.8, h = 0.9, d = 1.4, role = 'B', joint = 'legBL' },
			{ x = 1.7, y = 0.8, z = 1.8, w = 0.8, h = 0.9, d = 1.4, role = 'B', joint = 'legBR' },
		},
		joints = {
			head = { 0, 2.2, -1.0 },
			tail = { 0, 1.8, 2.4 },
			legFL = { -1.7, 1.7, -1.0 },
			legFR = { 1.7, 1.7, -1.0 },
			legBL = { -1.7, 1.7, 1.8 },
			legBR = { 1.7, 1.7, 1.8 },
		},
		headTop = 4.4,
		headY = 2.4,
		wingY = 2.2,
	}
end

local function chick(): Spec
	return {
		boxes = {
			{ x = 0, y = 0.8, z = 0, w = 3.2, h = 3.0, d = 3.2, role = 'B' },
			{ x = 0, y = 3.8, z = -0.3, w = 2.6, h = 2.4, d = 2.6, role = 'B', joint = 'head' },
			{ x = 0, y = 4.4, z = -2.05, w = 0.9, h = 0.6, d = 1.0, role = 'G', joint = 'head' },
			{ x = -0.8, y = 5.3, z = -1.65, w = 0.5, h = 0.6, d = 0.2, role = 'E', joint = 'head' },
			{ x = 0.8, y = 5.3, z = -1.65, w = 0.5, h = 0.6, d = 0.2, role = 'E', joint = 'head' },
			{ x = 0, y = 6.2, z = -0.2, w = 0.7, h = 0.9, d = 0.7, role = 'A', joint = 'head' },
			{ x = -1.8, y = 1.6, z = 0.2, w = 0.45, h = 1.8, d = 2.0, role = 'A', joint = 'wingL' },
			{ x = 1.8, y = 1.6, z = 0.2, w = 0.45, h = 1.8, d = 2.0, role = 'A', joint = 'wingR' },
			{ x = -0.9, y = 0, z = -0.3, w = 0.9, h = 0.7, d = 1.2, role = 'G', joint = 'legFL' },
			{ x = 0.9, y = 0, z = -0.3, w = 0.9, h = 0.7, d = 1.2, role = 'G', joint = 'legFR' },
			{ x = 0, y = 2.4, z = 1.8, w = 1.0, h = 0.8, d = 1.0, role = 'A', joint = 'tail' },
		},
		joints = {
			head = { 0, 4.2, -0.3 },
			wingL = { -1.6, 2.6, 0.2 },
			wingR = { 1.6, 2.6, 0.2 },
			legFL = { -0.9, 0.9, -0.3 },
			legFR = { 0.9, 0.9, -0.3 },
			tail = { 0, 2.6, 1.2 },
		},
		headTop = 7.1,
		headY = 5.0,
		wingY = 2.6,
	}
end

local function penguin(): Spec
	return {
		boxes = {
			{ x = 0, y = 0, z = 0, w = 3.0, h = 3.8, d = 2.8, role = 'B' },
			{ x = 0, y = 0.2, z = -1.35, w = 2.2, h = 3.2, d = 0.2, role = 'W' },
			{ x = 0, y = 3.8, z = -0.1, w = 2.4, h = 2.2, d = 2.4, role = 'B', joint = 'head' },
			{ x = 0, y = 4.4, z = -1.6, w = 0.8, h = 0.5, d = 1.0, role = 'G', joint = 'head' },
			{ x = -0.7, y = 5.0, z = -1.3, w = 0.5, h = 0.6, d = 0.2, role = 'E', joint = 'head' },
			{ x = 0.7, y = 5.0, z = -1.3, w = 0.5, h = 0.6, d = 0.2, role = 'E', joint = 'head' },
			{ x = -1.7, y = 1.6, z = 0, w = 0.45, h = 2.2, d = 1.6, role = 'A', joint = 'wingL' },
			{ x = 1.7, y = 1.6, z = 0, w = 0.45, h = 2.2, d = 1.6, role = 'A', joint = 'wingR' },
			{ x = -0.8, y = 0, z = -0.6, w = 1.0, h = 0.5, d = 1.4, role = 'G', joint = 'legFL' },
			{ x = 0.8, y = 0, z = -0.6, w = 1.0, h = 0.5, d = 1.4, role = 'G', joint = 'legFR' },
		},
		joints = {
			head = { 0, 4.0, 0 },
			wingL = { -1.5, 3.4, 0 },
			wingR = { 1.5, 3.4, 0 },
			legFL = { -0.8, 0.5, -0.2 },
			legFR = { 0.8, 0.5, -0.2 },
		},
		headTop = 6.0,
		headY = 4.8,
		wingY = 2.8,
	}
end

local function frog(): Spec
	return {
		boxes = {
			{ x = 0, y = 0.6, z = 0, w = 4.2, h = 2.2, d = 3.4, role = 'B' },
			{ x = -1.3, y = 2.8, z = -0.7, w = 1.3, h = 1.3, d = 1.3, role = 'B', joint = 'head' },
			{ x = 1.3, y = 2.8, z = -0.7, w = 1.3, h = 1.3, d = 1.3, role = 'B', joint = 'head' },
			{ x = -1.3, y = 3.4, z = -1.42, w = 0.55, h = 0.65, d = 0.2, role = 'E', joint = 'head' },
			{ x = 1.3, y = 3.4, z = -1.42, w = 0.55, h = 0.65, d = 0.2, role = 'E', joint = 'head' },
			{ x = 0, y = 1.4, z = -1.76, w = 3.2, h = 0.35, d = 0.2, role = 'D', joint = 'head' },
			{ x = 0, y = 0.65, z = -1.74, w = 2.4, h = 0.9, d = 0.15, role = 'W' },
			{ x = -1.6, y = 2.8, z = 0.9, w = 0.8, h = 0.4, d = 0.8, role = 'A', joint = 'legBL' },
			{ x = 1.6, y = 2.8, z = 0.9, w = 0.8, h = 0.4, d = 0.8, role = 'A', joint = 'legBR' },
			{ x = -2.2, y = 0, z = 0.4, w = 1.0, h = 1.0, d = 2.2, role = 'A', joint = 'legBL' },
			{ x = 2.2, y = 0, z = 0.4, w = 1.0, h = 1.0, d = 2.2, role = 'A', joint = 'legBR' },
			{ x = -1.2, y = 0, z = -1.2, w = 0.8, h = 0.8, d = 1.0, role = 'A', joint = 'legFL' },
			{ x = 1.2, y = 0, z = -1.2, w = 0.8, h = 0.8, d = 1.0, role = 'A', joint = 'legFR' },
		},
		joints = {
			head = { 0, 2.6, -0.7 },
			legFL = { -1.2, 0.8, -1.2 },
			legFR = { 1.2, 0.8, -1.2 },
			legBL = { -1.9, 1.6, 0.4 },
			legBR = { 1.9, 1.6, 0.4 },
		},
		headTop = 4.1,
		headY = 3.3,
		wingY = 1.6,
	}
end

local function slime(): Spec
	return {
		boxes = {
			{ x = 0, y = 0, z = 0, w = 3.8, h = 2.0, d = 3.4, role = 'B' },
			{ x = 0, y = 2.0, z = 0, w = 2.8, h = 1.1, d = 2.6, role = 'B' },
			{ x = 0, y = 3.1, z = 0, w = 1.6, h = 0.6, d = 1.6, role = 'B' },
			{ x = -0.85, y = 1.15, z = -1.72, w = 0.55, h = 0.75, d = 0.2, role = 'E', joint = 'head' },
			{ x = 0.85, y = 1.15, z = -1.72, w = 0.55, h = 0.75, d = 0.2, role = 'E', joint = 'head' },
			{ x = 0, y = 0.5, z = -1.72, w = 0.9, h = 0.3, d = 0.2, role = 'D', joint = 'head' },
			{ x = -1.0, y = 2.45, z = -1.35, w = 0.6, h = 0.25, d = 0.15, role = 'W', joint = 'head' },
			{ x = 0.6, y = 2.55, z = -1.3, w = 0.6, h = 0.25, d = 0.15, role = 'W', joint = 'head' },
		},
		joints = {
			head = { 0, 1.4, -0.6 },
		},
		headTop = 3.7,
		headY = 2.4,
		wingY = 1.2,
	}
end

local function dino(): Spec
	return {
		boxes = {
			{ x = 0, y = 2.4, z = 0.6, w = 3.2, h = 2.4, d = 4.4, role = 'B' },
			{ x = 0, y = 2.6, z = -1.6, w = 2.2, h = 1.4, d = 0.2, role = 'W' },
			{ x = 0, y = 4.6, z = -1.6, w = 1.4, h = 1.8, d = 1.4, role = 'B', joint = 'head' },
			{ x = 0, y = 6.2, z = -2.0, w = 2.4, h = 1.8, d = 2.6, role = 'B', joint = 'head' },
			{ x = 0, y = 6.4, z = -3.4, w = 1.4, h = 1.0, d = 0.8, role = 'W', joint = 'head' },
			{ x = -0.9, y = 7.0, z = -3.0, w = 0.55, h = 0.6, d = 0.25, role = 'E', joint = 'head' },
			{ x = 0.9, y = 7.0, z = -3.0, w = 0.55, h = 0.6, d = 0.25, role = 'E', joint = 'head' },
			{ x = 0, y = 8.0, z = -1.8, w = 0.5, h = 0.9, d = 1.4, role = 'A', joint = 'head' },
			{ x = 0, y = 2.6, z = 3.0, w = 1.4, h = 1.4, d = 1.6, role = 'A', joint = 'tail' },
			{ x = 0, y = 3.0, z = 4.2, w = 1.0, h = 1.0, d = 1.4, role = 'A', joint = 'tail' },
			{ x = -1.05, y = 0, z = -1.2, w = 0.95, h = 2.4, d = 0.95, role = 'B', joint = 'legFL' },
			{ x = 1.05, y = 0, z = -1.2, w = 0.95, h = 2.4, d = 0.95, role = 'B', joint = 'legFR' },
			{ x = -1.05, y = 0, z = 1.8, w = 0.95, h = 2.4, d = 0.95, role = 'B', joint = 'legBL' },
			{ x = 1.05, y = 0, z = 1.8, w = 0.95, h = 2.4, d = 0.95, role = 'B', joint = 'legBR' },
		},
		joints = {
			head = { 0, 4.6, -1.4 },
			tail = { 0, 3.0, 2.4 },
			legFL = { -1.05, 2.4, -1.2 },
			legFR = { 1.05, 2.4, -1.2 },
			legBL = { -1.05, 2.4, 1.8 },
			legBR = { 1.05, 2.4, 1.8 },
		},
		headTop = 9.0,
		headY = 6.4,
		wingY = 3.6,
	}
end

local function fish(): Spec
	return {
		boxes = {
			{ x = 0, y = 0.6, z = 0, w = 3.0, h = 2.4, d = 3.6, role = 'B' },
			{ x = 0, y = 0.7, z = -0.2, w = 2.2, h = 1.4, d = 0.2, role = 'W' },
			{ x = 0, y = 0.8, z = 2.3, w = 0.4, h = 2.2, d = 1.4, role = 'A', joint = 'tail' },
			{ x = 0, y = 1.4, z = 3.0, w = 0.35, h = 2.0, d = 1.0, role = 'A', joint = 'tail' },
			{ x = 0, y = 2.9, z = 0, w = 0.35, h = 1.0, d = 1.8, role = 'A' },
			{ x = -1.7, y = 0.8, z = -0.2, w = 0.4, h = 1.4, d = 1.4, role = 'A', joint = 'wingL' },
			{ x = 1.7, y = 0.8, z = -0.2, w = 0.4, h = 1.4, d = 1.4, role = 'A', joint = 'wingR' },
			{ x = -0.8, y = 1.9, z = -1.7, w = 0.55, h = 0.6, d = 0.25, role = 'E', joint = 'head' },
			{ x = 0.8, y = 1.9, z = -1.7, w = 0.55, h = 0.6, d = 0.25, role = 'E', joint = 'head' },
			{ x = 0, y = 1.0, z = -1.86, w = 0.7, h = 0.4, d = 0.2, role = 'D', joint = 'head' },
		},
		joints = {
			head = { 0, 1.4, -1.2 },
			tail = { 0, 1.4, 1.8 },
			wingL = { -1.6, 1.5, -0.2 },
			wingR = { 1.6, 1.5, -0.2 },
		},
		headTop = 3.4,
		headY = 1.8,
		wingY = 1.4,
	}
end

local function bug(): Spec
	return {
		boxes = {
			{ x = 0, y = 0.6, z = 0.9, w = 2.4, h = 1.8, d = 2.2, role = 'B', joint = 'tail' },
			{ x = 0, y = 0.8, z = -0.5, w = 2.0, h = 1.6, d = 1.6, role = 'B' },
			{ x = 0, y = 1.0, z = -1.8, w = 1.6, h = 1.4, d = 1.4, role = 'B', joint = 'head' },
			{ x = -0.5, y = 1.6, z = -2.45, w = 0.45, h = 0.55, d = 0.2, role = 'E', joint = 'head' },
			{ x = 0.5, y = 1.6, z = -2.45, w = 0.45, h = 0.55, d = 0.2, role = 'E', joint = 'head' },
			{ x = -0.5, y = 2.3, z = -2.2, w = 0.25, h = 1.0, d = 0.25, role = 'A', joint = 'head' },
			{ x = 0.5, y = 2.3, z = -2.2, w = 0.25, h = 1.0, d = 0.25, role = 'A', joint = 'head' },
			{ x = -0.7, y = 2.3, z = 0.2, w = 1.6, h = 0.2, d = 2.2, role = 'A', joint = 'wingL' },
			{ x = 0.7, y = 2.3, z = 0.2, w = 1.6, h = 0.2, d = 2.2, role = 'A', joint = 'wingR' },
			{ x = -1.2, y = 0.2, z = -0.9, w = 0.3, h = 0.8, d = 0.3, role = 'D', joint = 'legFL' },
			{ x = 1.2, y = 0.2, z = -0.9, w = 0.3, h = 0.8, d = 0.3, role = 'D', joint = 'legFR' },
			{ x = -1.3, y = 0.2, z = 0.2, w = 0.3, h = 0.8, d = 0.3, role = 'D', joint = 'legML' },
			{ x = 1.3, y = 0.2, z = 0.2, w = 0.3, h = 0.8, d = 0.3, role = 'D', joint = 'legMR' },
			{ x = -1.1, y = 0.2, z = 1.3, w = 0.3, h = 0.8, d = 0.3, role = 'D', joint = 'legBL' },
			{ x = 1.1, y = 0.2, z = 1.3, w = 0.3, h = 0.8, d = 0.3, role = 'D', joint = 'legBR' },
		},
		joints = {
			head = { 0, 1.2, -1.4 },
			tail = { 0, 1.4, 0.4 },
			wingL = { -0.6, 2.4, 0.2 },
			wingR = { 0.6, 2.4, 0.2 },
			legFL = { -1.0, 1.0, -0.9 },
			legFR = { 1.0, 1.0, -0.9 },
			legML = { -1.1, 0.9, 0.2 },
			legMR = { 1.1, 0.9, 0.2 },
			legBL = { -1.0, 0.9, 1.3 },
			legBR = { 1.0, 0.9, 1.3 },
		},
		headTop = 3.4,
		headY = 1.8,
		wingY = 2.3,
	}
end

local function crab(): Spec
	return {
		boxes = {
			{ x = 0, y = 0.4, z = 0, w = 4.2, h = 1.6, d = 2.8, role = 'B' },
			{ x = 0, y = 0.5, z = -1.45, w = 3.0, h = 0.9, d = 0.2, role = 'W' },
			{ x = -0.9, y = 2.0, z = -0.8, w = 0.5, h = 0.9, d = 0.5, role = 'B', joint = 'head' },
			{ x = 0.9, y = 2.0, z = -0.8, w = 0.5, h = 0.9, d = 0.5, role = 'B', joint = 'head' },
			{ x = -0.9, y = 2.7, z = -0.9, w = 0.55, h = 0.6, d = 0.3, role = 'E', joint = 'head' },
			{ x = 0.9, y = 2.7, z = -0.9, w = 0.55, h = 0.6, d = 0.3, role = 'E', joint = 'head' },
			{ x = -2.6, y = 0.8, z = -1.0, w = 1.2, h = 0.8, d = 1.4, role = 'A', joint = 'armL' },
			{ x = 2.6, y = 0.8, z = -1.0, w = 1.2, h = 0.8, d = 1.4, role = 'A', joint = 'armR' },
			{ x = -3.1, y = 0.8, z = -1.8, w = 0.8, h = 0.8, d = 0.6, role = 'A', joint = 'armL' },
			{ x = 3.1, y = 0.8, z = -1.8, w = 0.8, h = 0.8, d = 0.6, role = 'A', joint = 'armR' },
			{ x = -2.0, y = 0, z = -0.9, w = 0.4, h = 0.9, d = 0.4, role = 'B', joint = 'legFL' },
			{ x = 2.0, y = 0, z = -0.9, w = 0.4, h = 0.9, d = 0.4, role = 'B', joint = 'legFR' },
			{ x = -2.2, y = 0, z = 0.3, w = 0.4, h = 0.9, d = 0.4, role = 'B', joint = 'legML' },
			{ x = 2.2, y = 0, z = 0.3, w = 0.4, h = 0.9, d = 0.4, role = 'B', joint = 'legMR' },
			{ x = -2.0, y = 0, z = 1.4, w = 0.4, h = 0.9, d = 0.4, role = 'B', joint = 'legBL' },
			{ x = 2.0, y = 0, z = 1.4, w = 0.4, h = 0.9, d = 0.4, role = 'B', joint = 'legBR' },
		},
		joints = {
			head = { 0, 1.8, -0.8 },
			armL = { -2.0, 1.2, -1.0 },
			armR = { 2.0, 1.2, -1.0 },
			legFL = { -2.0, 1.0, -0.9 },
			legFR = { 2.0, 1.0, -0.9 },
			legML = { -2.2, 1.0, 0.3 },
			legMR = { 2.2, 1.0, 0.3 },
			legBL = { -2.0, 1.0, 1.4 },
			legBR = { 2.0, 1.0, 1.4 },
		},
		headTop = 3.6,
		headY = 2.2,
		wingY = 1.4,
	}
end

local builders: { [string]: () -> Spec } = {
	cat = function()
		return quadruped('cat')
	end,
	dog = function()
		return quadruped('dog')
	end,
	bunny = function()
		return quadruped('bunny')
	end,
	bear = function()
		return quadruped('bear')
	end,
	sheep = sheep,
	lizard = lizard,
	chick = chick,
	penguin = penguin,
	frog = frog,
	slime = slime,
	dino = dino,
	fish = fish,
	bug = bug,
	crab = crab,
}

local TEMPLATE_ORDER = { 'cat', 'dog', 'bunny', 'bear', 'sheep', 'lizard', 'chick', 'penguin', 'frog', 'slime', 'dino', 'fish', 'bug', 'crab' }

local function hashFor(id: string): number
	local hash = 0
	for i = 1, #id do
		hash = (hash * 31 + string.byte(id, i)) % 9973
	end
	return hash
end

function PetFactory.colorsFor(petId: string, mutation: string?): (Color3, Color3)
	local def = Pets.byId[petId]
	if not def then
		return Color3.fromRGB(200, 210, 224), Color3.fromRGB(255, 255, 255)
	end
	local rarity = Rarities.defs[def.rarity] or Rarities.defs.Common
	local hash = hashFor(def.id)
	local palette = tierPalettes[def.tier] or tierPalettes[1]
	local bodyColor = palette[(hash % #palette) + 1]
	local accentColor = palette[(math.floor(hash / 7) % #palette) + 1]
	local mutationDef = mutation and Mutations.defs[mutation] or nil
	if mutationDef then
		bodyColor = bodyColor:Lerp(mutationDef.color, 0.42)
		accentColor = accentColor:Lerp(mutationDef.color, 0.5)
	end
	bodyColor = bodyColor:Lerp(rarity.color, 0.12)
	local bh, bs, bv = bodyColor:ToHSV()
	bodyColor = Color3.fromHSV(bh, math.min(1, bs * 1.42), math.min(1, bv * 1.1))
	local ah, as, av = accentColor:ToHSV()
	accentColor = Color3.fromHSV(ah, math.min(1, as * 1.42), math.min(1, av * 1.1))
	return bodyColor, accentColor
end

function PetFactory.archetypeFor(petId: string): string
	local def = Pets.byId[petId]
	if not def then
		return 'cat'
	end
	return TEMPLATE_ORDER[(hashFor(def.id) % #TEMPLATE_ORDER) + 1]
end

local function makeHost(name: string, position: Vector3, parent: Instance): Part
	local p = Instance.new('Part')
	p.Name = name
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = CFrame.new(position)
	p.Parent = parent
	return p
end

local function extraBlock(name: string, color: Color3, material: Enum.Material, size: Vector3, cf: CFrame, parent: Instance, transparency: number?): Part
	local p = Instance.new('Part')
	p.Name = name
	p.Shape = Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.Material = material
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if transparency then
		p.Transparency = transparency
	end
	p.Parent = parent
	return p
end

local function addHat(_model: Model, hatId: string, spec: Spec, cell: number, addExtra: (string, Color3, Enum.Material, Vector3, CFrame, string, Vector3?, number?) -> Part)
	local z = -cell * 1.8
	local top = spec.headTop * cell
	local pivot = jointPivot(spec, 'head', cell)
	if hatId == 'top' then
		addExtra('HatBrim', Color3.fromRGB(24, 26, 40), Enum.Material.SmoothPlastic, Vector3.new(cell * 3.0, cell * 0.28, cell * 3.0), CFrame.new(0, top + cell * 0.2, z), 'head', pivot)
		addExtra('HatCrown', Color3.fromRGB(24, 26, 40), Enum.Material.SmoothPlastic, Vector3.new(cell * 2.0, cell * 1.5, cell * 2.0), CFrame.new(0, top + cell * 1.05, z), 'head', pivot)
		addExtra('HatBand', Color3.fromRGB(255, 92, 200), Enum.Material.Neon, Vector3.new(cell * 2.08, cell * 0.28, cell * 2.08), CFrame.new(0, top + cell * 0.55, z), 'head', pivot)
	elseif hatId == 'crown' then
		local gold = Color3.fromRGB(255, 208, 70)
		addExtra('HatCrown', gold, Enum.Material.Neon, Vector3.new(cell * 2.4, cell * 0.5, cell * 2.2), CFrame.new(0, top + cell * 0.25, z), 'head', pivot)
		for i = -1, 1 do
			addExtra('HatSpike', gold, Enum.Material.Neon, Vector3.new(cell * 0.5, cell * 0.8, cell * 0.4), CFrame.new(i * cell * 0.8, top + cell * 0.85, z), 'head', pivot)
		end
	elseif hatId == 'wizard' then
		local violet = Color3.fromRGB(150, 112, 255)
		addExtra('HatBrim', violet, Enum.Material.SmoothPlastic, Vector3.new(cell * 3.0, cell * 0.28, cell * 3.0), CFrame.new(0, top + cell * 0.2, z), 'head', pivot)
		addExtra('HatCone', violet, Enum.Material.SmoothPlastic, Vector3.new(cell * 2.0, cell * 0.85, cell * 2.0), CFrame.new(0, top + cell * 0.72, z), 'head', pivot)
		addExtra('HatCone', violet, Enum.Material.SmoothPlastic, Vector3.new(cell * 1.25, cell * 0.75, cell * 1.25), CFrame.new(0, top + cell * 1.5, z), 'head', pivot)
		addExtra('HatTip', Color3.fromRGB(64, 224, 255), Enum.Material.Neon, Vector3.new(cell * 0.5, cell * 0.5, cell * 0.5), CFrame.new(0, top + cell * 2.1, z), 'head', pivot)
	elseif hatId == 'halo' then
		local gold = Color3.fromRGB(255, 232, 120)
		for i = 0, 7 do
			local a = (i / 8) * math.pi * 2
			addExtra('Halo', gold, Enum.Material.Neon, Vector3.new(cell * 0.5, cell * 0.22, cell * 0.5), CFrame.new(math.cos(a) * cell * 1.35, top + cell * 1.15, z + math.sin(a) * cell * 1.35), 'head', pivot)
		end
	elseif hatId == 'party' then
		addExtra('HatCone', Color3.fromRGB(255, 92, 200), Enum.Material.SmoothPlastic, Vector3.new(cell * 1.9, cell * 0.5, cell * 1.9), CFrame.new(0, top + cell * 0.3, z), 'head', pivot)
		addExtra('HatCone', Color3.fromRGB(64, 224, 255), Enum.Material.SmoothPlastic, Vector3.new(cell * 1.35, cell * 0.55, cell * 1.35), CFrame.new(0, top + cell * 0.82, z), 'head', pivot)
		addExtra('HatCone', Color3.fromRGB(255, 208, 70), Enum.Material.SmoothPlastic, Vector3.new(cell * 0.8, cell * 0.55, cell * 0.8), CFrame.new(0, top + cell * 1.35, z), 'head', pivot)
		addExtra('HatPom', Color3.fromRGB(255, 255, 255), Enum.Material.Neon, Vector3.new(cell * 0.5, cell * 0.5, cell * 0.5), CFrame.new(0, top + cell * 1.85, z), 'head', pivot)
	elseif hatId == 'flower' then
		local colors = { Color3.fromRGB(255, 130, 176), Color3.fromRGB(255, 224, 120), Color3.fromRGB(120, 220, 255) }
		for i = 0, 5 do
			local a = (i / 6) * math.pi * 2
			addExtra('FlowerPetal', colors[(i % 3) + 1], Enum.Material.SmoothPlastic, Vector3.new(cell * 0.55, cell * 0.28, cell * 0.55), CFrame.new(math.cos(a) * cell * 1.15, top + cell * 0.35, z + math.sin(a) * cell * 1.15), 'head', pivot)
		end
		addExtra('FlowerCenter', Color3.fromRGB(255, 208, 70), Enum.Material.Neon, Vector3.new(cell * 0.55, 0.34 * cell, cell * 0.55), CFrame.new(0, top + cell * 0.4, z), 'head', pivot)
	elseif hatId == 'beanie' then
		addExtra('HatBeanie', Color3.fromRGB(255, 112, 138), Enum.Material.Fabric, Vector3.new(cell * 2.5, cell * 1.15, cell * 2.5), CFrame.new(0, top + cell * 0.55, z), 'head', pivot)
		addExtra('HatBeanieBand', Color3.fromRGB(255, 224, 168), Enum.Material.Fabric, Vector3.new(cell * 2.62, cell * 0.34, cell * 2.62), CFrame.new(0, top + cell * 0.14, z), 'head', pivot)
		addExtra('HatPom', Color3.fromRGB(255, 240, 220), Enum.Material.Fabric, Vector3.new(cell * 0.6, cell * 0.6, cell * 0.6), CFrame.new(0, top + cell * 1.3, z), 'head', pivot)
	elseif hatId == 'headphones' then
		local dark = Color3.fromRGB(44, 48, 72)
		local glow = Color3.fromRGB(64, 224, 255)
		addExtra('HatBand', dark, Enum.Material.SmoothPlastic, Vector3.new(cell * 2.7, cell * 0.26, cell * 0.6), CFrame.new(0, top + cell * 1.15, z), 'head', pivot)
		for i = -1, 1, 2 do
			addExtra('HatCup', dark, Enum.Material.SmoothPlastic, Vector3.new(cell * 0.6, cell * 1.25, cell * 1.25), CFrame.new(i * cell * 1.35, top + cell * 0.7, z), 'head', pivot)
			addExtra('HatCupGlow', glow, Enum.Material.Neon, Vector3.new(cell * 0.68, cell * 0.62, cell * 0.62), CFrame.new(i * cell * 1.35, top + cell * 0.7, z), 'head', pivot)
		end
	elseif hatId == 'sprout' then
		local leaf = Color3.fromRGB(96, 224, 120)
		addExtra('HatStem', leaf, Enum.Material.SmoothPlastic, Vector3.new(cell * 0.28, cell * 0.75, cell * 0.28), CFrame.new(0, top + cell * 0.45, z), 'head', pivot)
		for i = -1, 1, 2 do
			addExtra('HatLeaf', leaf, Enum.Material.SmoothPlastic, Vector3.new(cell * 0.95, cell * 0.2, cell * 0.55), CFrame.new(i * cell * 0.5, top + cell * 0.95, z) * CFrame.Angles(0, 0, i * 0.5), 'head', pivot)
		end
	elseif hatId == 'bow' then
		local pink = Color3.fromRGB(255, 92, 170)
		addExtra('HatKnot', pink, Enum.Material.SmoothPlastic, Vector3.new(cell * 0.45, cell * 0.45, cell * 0.45), CFrame.new(0, top + cell * 0.25, z), 'head', pivot)
		for i = -1, 1, 2 do
			addExtra('HatBow', pink, Enum.Material.SmoothPlastic, Vector3.new(cell * 1.0, cell * 0.7, cell * 0.3), CFrame.new(i * cell * 0.72, top + cell * 0.28, z) * CFrame.Angles(0, 0, i * 0.25), 'head', pivot)
		end
	elseif hatId == 'visor' then
		addExtra('HatVisorBand', Color3.fromRGB(255, 208, 70), Enum.Material.SmoothPlastic, Vector3.new(cell * 2.5, cell * 0.34, cell * 2.4), CFrame.new(0, top + cell * 0.18, z), 'head', pivot)
		addExtra('HatVisor', Color3.fromRGB(64, 224, 255), Enum.Material.Neon, Vector3.new(cell * 2.0, cell * 0.14, cell * 1.1), CFrame.new(0, top + cell * 0.42, z - cell * 1.25), 'head', pivot)
	elseif hatId == 'propeller' then
		local cap = Color3.fromRGB(255, 112, 138)
		addExtra('HatCap', cap, Enum.Material.SmoothPlastic, Vector3.new(cell * 2.3, cell * 0.55, cell * 2.3), CFrame.new(0, top + cell * 0.32, z), 'head', pivot)
		addExtra('HatCapTop', cap, Enum.Material.SmoothPlastic, Vector3.new(cell * 1.5, cell * 0.4, cell * 1.5), CFrame.new(0, top + cell * 0.75, z), 'head', pivot)
		addExtra('HatRotor', Color3.fromRGB(255, 208, 70), Enum.Material.SmoothPlastic, Vector3.new(cell * 2.2, cell * 0.12, cell * 0.4), CFrame.new(0, top + cell * 1.1, z), 'head', pivot)
		addExtra('HatRotor', Color3.fromRGB(64, 224, 255), Enum.Material.SmoothPlastic, Vector3.new(cell * 0.4, cell * 0.12, cell * 2.2), CFrame.new(0, top + cell * 1.1, z), 'head', pivot)
	end
end

function PetFactory.build(petId: string, mutation: string?, scaleFactor: number?, hatId: string?, evo: number?): Model
	local def = Pets.byId[petId]
	assert(def, 'unknown pet ' .. tostring(petId))
	local rarity = Rarities.defs[def.rarity]
	local scale = 1.14 + 0.09 * (rarity.index - 1)
	local cell = 0.6 * scale
	local hash = hashFor(def.id)
	local mutationDef = mutation and Mutations.defs[mutation] or nil
	local bodyColor, accentColor = PetFactory.colorsFor(petId, mutation)
	local kind = PetFactory.archetypeFor(petId)
	local spec = builders[kind]()

	local model = PixelArt.buildBoxes({
		name = 'Pet_' .. def.id,
		cell = cell,
		boxes = spec.boxes,
		colors = {
			B = { color = bodyColor, material = Enum.Material.SmoothPlastic, shadow = true },
			W = { color = bodyColor:Lerp(Color3.fromRGB(255, 255, 255), 0.58), material = Enum.Material.SmoothPlastic },
			A = { color = accentColor, material = Enum.Material.SmoothPlastic },
			E = { color = Color3.fromRGB(18, 22, 34), material = Enum.Material.SmoothPlastic },
			D = { color = Color3.fromRGB(46, 34, 50), material = Enum.Material.SmoothPlastic },
			P = { color = Color3.fromRGB(255, 150, 176), material = Enum.Material.SmoothPlastic },
			G = { color = Color3.fromRGB(255, 190, 70), material = Enum.Material.SmoothPlastic },
		},
	})

	for _, desc in model:GetDescendants() do
		if desc:IsA('BasePart') then
			local jointAttr = desc:GetAttribute('Joint')
			local joint: string = if type(jointAttr) == 'string' then jointAttr else 'body'
			local jt = spec.joints[joint] or spec.joints.body or { 0, 0, 0 }
			desc:SetAttribute('Joint', joint)
			desc:SetAttribute('Pivot', v3(jt) * cell)
			if desc.Name == 'Eye' then
				desc.Size = desc.Size * Vector3.new(1.24, 1.3, 1.1)
				desc.CFrame = desc.CFrame * CFrame.new(0, 0, -cell * 0.05)
			end
		end
	end

	local function addExtra(name: string, color: Color3, material: Enum.Material, size: Vector3, cf: CFrame, joint: string, pivot: Vector3?, transparency: number?): Part
		local p = extraBlock(name, color, material, size, cf, model, transparency)
		p:SetAttribute('Joint', joint)
		local jt = spec.joints[joint]
		local pivotVec = pivot or (if jt then v3(jt) * cell else Vector3.zero)
		p:SetAttribute('Pivot', pivotVec)
		return p
	end

	local root = makeHost('Root', Vector3.new(0, 0, 0), model)
	model.PrimaryPart = root
	local head = makeHost('Head', Vector3.new(0, spec.headY * cell, -cell), model)

	local neckBox: any = nil
	local faceBox: any = nil
	for _, b in spec.boxes do
		if b.role == 'B' and b.joint == 'head' then
			if neckBox == nil or b.y < neckBox.y then
				neckBox = b
			end
			if faceBox == nil or b.w * b.h * b.d > faceBox.w * faceBox.h * faceBox.d then
				faceBox = b
			end
		end
	end
	local firstEye: any = nil
	for _, b in spec.boxes do
		if b.role == 'E' then
			if firstEye == nil then
				firstEye = b
			end
			local ex = b.x * cell
			local ey = (b.y + b.h * 0.66) * cell
			local ez = (b.z - b.d * 0.5 - 0.05) * cell
			local shineSize = Vector3.new(b.w * cell * 0.3, b.h * cell * 0.3, cell * 0.14)
			local joint = if type(b.joint) == 'string' then b.joint else 'head'
			addExtra('Eye', Color3.fromRGB(255, 255, 255), Enum.Material.Neon, shineSize, CFrame.new(ex - b.w * cell * 0.16, ey + b.h * cell * 0.06, ez), joint, nil)
			addExtra('Eye', Color3.fromRGB(255, 255, 255), Enum.Material.Neon, shineSize * 0.55, CFrame.new(ex + b.w * cell * 0.14, ey - b.h * cell * 0.16, ez), joint, nil)
		end
	end
	local headPivotForExtras = jointPivot(spec, 'head', cell)
	if faceBox then
		local cheekSize = Vector3.new(cell * 0.56, cell * 0.3, cell * 0.1)
		local cheekY = (faceBox.y + faceBox.h * 0.32) * cell
		local cheekZ = (faceBox.z - faceBox.d * 0.5 - 0.04) * cell
		for _, side in { -1, 1 } do
			addExtra('Cheek', Color3.fromRGB(255, 150, 176), Enum.Material.SmoothPlastic, cheekSize, CFrame.new(faceBox.x * cell + side * faceBox.w * cell * 0.32, cheekY, cheekZ), 'head', headPivotForExtras, 0.12)
		end
	elseif firstEye then
		local cheekSize = Vector3.new(cell * 0.5, cell * 0.26, cell * 0.1)
		local cheekY = (firstEye.y - 0.32) * cell
		local cheekZ = (firstEye.z - firstEye.d * 0.5 - 0.04) * cell
		for _, side in { -1, 1 } do
			addExtra('Cheek', Color3.fromRGB(255, 150, 176), Enum.Material.SmoothPlastic, cheekSize, CFrame.new(firstEye.x * cell + side * cell * 0.95, cheekY, cheekZ), 'head', headPivotForExtras, 0.12)
		end
	end
	if neckBox then
		local collarColor = rarity.color:Lerp(Color3.fromRGB(36, 30, 52), 0.18)
		local collarSize = Vector3.new(neckBox.w * cell * 0.94, cell * 0.3, neckBox.d * cell * 0.86)
		local collarY = neckBox.y * cell - cell * 0.09
		addExtra('Collar', collarColor, Enum.Material.SmoothPlastic, collarSize, CFrame.new(neckBox.x * cell, collarY, neckBox.z * cell), 'body', nil)
		local bellZ = (neckBox.z - neckBox.d * 0.5) * cell - cell * 0.14
		local bell = addExtra('Bell', Color3.fromRGB(255, 208, 70), Enum.Material.Neon, Vector3.new(cell * 0.44, cell * 0.44, cell * 0.44), CFrame.new(neckBox.x * cell, collarY - cell * 0.16, bellZ), 'body', nil)
		bell.CanTouch = false
	end
	local bodyBox: any = nil
	for _, b in spec.boxes do
		if b.role == 'B' and (b.joint == nil or b.joint == 'body') then
			bodyBox = b
			break
		end
	end
	if bodyBox then
		local side = if math.floor(hash / 3) % 2 == 0 then 1 else -1
		local spotSize = Vector3.new(cell * 0.8, cell * 0.16, cell * 0.8)
		addExtra('Patch', accentColor, Enum.Material.SmoothPlastic, spotSize, CFrame.new(bodyBox.x * cell + side * bodyBox.w * cell * 0.2, (bodyBox.y + bodyBox.h) * cell + cell * 0.02, (bodyBox.z + bodyBox.d * 0.12) * cell), 'body', nil, 0.05)
		addExtra('Stripe', accentColor, Enum.Material.SmoothPlastic, Vector3.new(cell * 0.14, cell * 0.66, cell * 0.86), CFrame.new(bodyBox.x * cell + side * (bodyBox.w * 0.5 + 0.04) * cell, (bodyBox.y + bodyBox.h * 0.56) * cell, bodyBox.z * cell), 'body', nil, 0.05)
		if rarity.index >= 4 then
			local gemSize = cell * 0.72
			addExtra('Emblem', rarity.glow, Enum.Material.Neon, Vector3.new(gemSize, gemSize, cell * 0.14), CFrame.new(bodyBox.x * cell, (bodyBox.y + bodyBox.h * 0.55) * cell, (bodyBox.z - bodyBox.d * 0.5 - 0.05) * cell) * CFrame.Angles(0, 0, math.rad(45)), 'body', nil, 0.05)
		end
	end

	local hasWings = kind == 'chick' or kind == 'penguin' or kind == 'bug' or kind == 'fish' or kind == 'crab'
	if rarity.index >= 5 and not hasWings then
		for _, side in { -1, 1 } do
			local pivot = Vector3.new(side * cell * 1.2, (spec.wingY + 1.1) * cell, cell * 1.1)
			addExtra(
				'Wing',
				rarity.color,
				Enum.Material.Neon,
				Vector3.new(cell * 1.5, cell * 2.3, cell * 0.5),
				CFrame.new(side * cell * 2.3, (spec.wingY + 1.1) * cell, cell * 1.1) * CFrame.Angles(0, math.rad(side * 20), math.rad(side * 24)),
				if side < 0 then 'wingL' else 'wingR',
				pivot,
				0.2
			)
		end
	end
	if rarity.index >= 7 then
		local gold = Color3.fromRGB(255, 197, 61)
		local headPivot = jointPivot(spec, 'head', cell)
		addExtra('Crown', gold, Enum.Material.Neon, Vector3.new(cell * 2.2, cell * 0.7, cell * 1.6), CFrame.new(0, (spec.headTop + 0.35) * cell, -cell * 1.8), 'head', headPivot)
		for _, side in { -1, 1 } do
			addExtra('Crown', gold, Enum.Material.Neon, Vector3.new(cell * 0.6, cell * 0.7, cell * 1.6), CFrame.new(side * cell * 0.8, (spec.headTop + 1.0) * cell, -cell * 1.8), 'head', headPivot)
		end
	end

	local evoStage = math.clamp(evo or 0, 0, 2)
	if evoStage >= 1 then
		local headPivot = jointPivot(spec, 'head', cell)
		addExtra('EvoCrest', rarity.glow, Enum.Material.Neon, Vector3.new(cell * 0.6, cell * 1.1, cell * 1.6), CFrame.new(0, (spec.headTop + 0.1) * cell, -cell * 1.5), 'head', headPivot, 0.1)
		addExtra('EvoTail', rarity.glow, Enum.Material.Neon, Vector3.new(cell * 0.9, cell * 0.9, cell * 0.9), CFrame.new(0, spec.wingY * cell, cell * 3.0), 'body', nil, 0.15)
	end
	if evoStage >= 2 then
		local headPivot = jointPivot(spec, 'head', cell)
		for i = 0, 9 do
			local a = (i / 10) * math.pi * 2
			addExtra('EvoHalo', Color3.fromRGB(255, 240, 170), Enum.Material.Neon, Vector3.new(cell * 0.42, cell * 0.18, cell * 0.42), CFrame.new(math.cos(a) * cell * 1.7, (spec.headTop + 1.5) * cell, -cell * 1.5 + math.sin(a) * cell * 1.7), 'head', headPivot)
		end
		local emitter = Instance.new('ParticleEmitter')
		emitter.Name = 'EvoSparkle'
		emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
		emitter.Rate = 9
		emitter.Lifetime = NumberRange.new(0.4, 0.9)
		emitter.Speed = NumberRange.new(0.5, 1.4)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.3)
		emitter.Color = ColorSequence.new(rarity.glow)
		emitter.Parent = head
	end

	if hatId then
		addHat(model, hatId, spec, cell, addExtra)
	end

	if rarity.index >= 3 then
		local glow = Instance.new('PointLight')
		glow.Name = 'Glow'
		glow.Color = rarity.color
		glow.Brightness = 1.2 + 0.35 * (rarity.index - 3)
		glow.Range = 7 + scale * 4
		glow.Parent = head
	end

	if rarity.index >= 6 then
		local emitter = Instance.new('ParticleEmitter')
		emitter.Name = 'Sparkle'
		emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
		emitter.Rate = if rarity.index == 7 then 26 else 13
		emitter.Lifetime = NumberRange.new(0.5, 1.1)
		emitter.Speed = NumberRange.new(0.8, 2.2)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.45)
		emitter.Color = ColorSequence.new(rarity.glow)
		emitter.Parent = head
	end

	if mutationDef then
		local aura = Instance.new('PointLight')
		aura.Name = 'MutationAura'
		aura.Color = mutationDef.color
		aura.Brightness = 2.2
		aura.Range = 8 + scale * 2
		aura.Parent = head
		local emitter = Instance.new('ParticleEmitter')
		emitter.Name = 'MutationBurst'
		emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
		emitter.Rate = 15
		emitter.Lifetime = NumberRange.new(0.4, 0.9)
		emitter.Speed = NumberRange.new(0.8, 2)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.38)
		local mutationColor: Color3 = mutationDef.color
		emitter.Color = ColorSequence.new(mutationColor)
		emitter.Parent = head
	end

	if scaleFactor and scaleFactor ~= 1 then
		for _, desc in model:GetDescendants() do
			if desc:IsA('BasePart') then
				desc.Size = desc.Size * scaleFactor
				local cf = desc.CFrame
				desc.CFrame = CFrame.new(cf.Position * scaleFactor) * cf.Rotation
				local pivotAttr = desc:GetAttribute('Pivot')
				if typeof(pivotAttr) == 'Vector3' then
					desc:SetAttribute('Pivot', (pivotAttr :: Vector3) * scaleFactor)
				end
			end
		end
	end

	return model
end

return PetFactory

