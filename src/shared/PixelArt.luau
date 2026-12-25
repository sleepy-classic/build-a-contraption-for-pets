--!strict

local PixelArt = {}

export type RoleStyle = {
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	shadow: boolean?,
}

export type Options = {
	name: string,
	template: { string },
	cell: number,
	depth: number,
	colors: { [string]: RoleStyle },
	outline: RoleStyle?,
}

type Rect = { row: number, col: number, w: number, h: number, role: string }

local function makeBlock(name: string, style: RoleStyle, size: Vector3, cf: CFrame, parent: Instance): Part
	local p = Instance.new('Part')
	p.Name = name
	p.Shape = Enum.PartType.Block
	p.Size = size
	p.Color = style.color
	p.Material = style.material or Enum.Material.SmoothPlastic
	p.CFrame = cf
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
	p.Parent = parent
	return p
end

local function mergeRects(grid: { { string } }, width: number, height: number): { Rect }
	local visited: { [number]: { [number]: boolean } } = {}
	for r = 1, height do
		visited[r] = {}
		for c = 1, width do
			visited[r][c] = false
		end
	end
	local rects: { Rect } = {}
	for r = 1, height do
		local row = grid[r]
		for c = 1, width do
			local ch = row[c]
			if ch ~= '.' and not visited[r][c] then
				local w = 0
				while c + w <= width and not visited[r][c + w] and row[c + w] == ch do
					w += 1
				end
				local h = 1
				while r + h <= height do
					local nextRow = grid[r + h]
					local fits = true
					for cc = c, c + w - 1 do
						if visited[r + h][cc] or nextRow[cc] ~= ch then
							fits = false
							break
						end
					end
					if not fits then
						break
					end
					h += 1
				end
				for rr = r, r + h - 1 do
					for cc = c, c + w - 1 do
						visited[rr][cc] = true
					end
				end
				table.insert(rects, { row = r, col = c, w = w, h = h, role = ch })
			end
		end
	end
	return rects
end

function PixelArt.build(opts: Options): Model
	local template = opts.template
	local rows = #template
	local width = 0
	for _, line in template do
		width = math.max(width, #line)
	end
	local pad = if opts.outline then 1 else 0
	local gw = width + pad * 2
	local gh = rows + pad * 2

	local function source(r: number, c: number): string
		local sr = r - pad
		local sc = c - pad
		if sr < 1 or sr > rows then
			return '.'
		end
		local line = template[sr]
		if sc < 1 or sc > #line then
			return '.'
		end
		return string.sub(line, sc, sc)
	end

	local grid: { { string } } = {}
	for r = 1, gh do
		grid[r] = {}
		for c = 1, gw do
			local ch = source(r, c)
			if ch == '.' and opts.outline then
				local n = source(r - 1, c) .. source(r + 1, c) .. source(r, c - 1) .. source(r, c + 1)
				if string.find(n, '[^%.]') then
					ch = 'O'
				end
			end
			grid[r][c] = ch
		end
	end

	local model = Instance.new('Model')
	model.Name = opts.name

	local cell = opts.cell
	local depth = opts.depth
	local rects = mergeRects(grid, gw, gh)
	for _, rect in rects do
		local style: RoleStyle? = if rect.role == 'O' then opts.outline else opts.colors[rect.role]
		if style then
			local isOutline = rect.role == 'O'
			local blockSize = Vector3.new(rect.w * cell, rect.h * cell, if isOutline then depth * 0.88 else depth)
			local cx = ((rect.col - 1) + rect.w / 2 - (gw + 1) / 2) * cell
			local cy = (gh - (rect.row - 1) - rect.h / 2) * cell
			local name = if isOutline then 'Outline' else 'Pixel'
			if rect.role == 'E' then
				name = 'Eye'
			elseif rect.role == 'W' then
				name = 'Belly'
			end
			makeBlock(name, style :: RoleStyle, blockSize, CFrame.new(cx, cy, 0), model)
		end
	end

	local root = makeBlock('Root', { color = Color3.new(1, 1, 1), transparency = 1 }, Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 0, 0), model)
	model.PrimaryPart = root
	return model
end

return PixelArt
