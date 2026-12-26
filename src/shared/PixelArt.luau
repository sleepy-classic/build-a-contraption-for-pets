--!strict

local PixelArt = {}

export type Box = { x: number, y: number, z: number, w: number, h: number, d: number, role: string, joint: string? }

export type RoleStyle = {
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	shadow: boolean?,
}

export type Options = {
	name: string,
	cell: number,
	boxes: { Box },
	colors: { [string]: RoleStyle },
}

function PixelArt.buildBoxes(opts: Options): Model
	local model = Instance.new('Model')
	model.Name = opts.name
	local cell = opts.cell
	for _, b in opts.boxes do
		local style = opts.colors[b.role]
		if style then
			local p = Instance.new('Part')
			if b.role == 'E' then
				p.Name = 'Eye'
			elseif b.role == 'W' then
				p.Name = 'Belly'
			else
				p.Name = 'Voxel'
			end
			p.Shape = Enum.PartType.Block
			p.Size = Vector3.new(b.w * cell, b.h * cell, b.d * cell)
			p.CFrame = CFrame.new(b.x * cell, (b.y + b.h / 2) * cell, b.z * cell)
			p.Color = style.color
			p.Material = style.material or Enum.Material.SmoothPlastic
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = style.shadow == true
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			if style.transparency then
				p.Transparency = style.transparency
			end
			if b.joint then
				p:SetAttribute('Joint', b.joint)
			end
			p.Parent = model
		end
	end
	return model
end

return PixelArt
