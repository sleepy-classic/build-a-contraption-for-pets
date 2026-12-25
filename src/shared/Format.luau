--!strict

local Format = {}

function Format.num(n: number): string
	n = math.floor(n + 0.5)
	if n >= 1e12 then
		return string.format('%.2fT', n / 1e12)
	elseif n >= 1e9 then
		return string.format('%.2fB', n / 1e9)
	elseif n >= 1e6 then
		return string.format('%.2fM', n / 1e6)
	elseif n >= 1e5 then
		return string.format('%.0fK', n / 1e3)
	elseif n >= 1e4 then
		return string.format('%.1fK', n / 1e3)
	end
	local s = tostring(n)
	local out = s:reverse():gsub('(%d%d%d)', '%1,'):reverse()
	if out:sub(1, 1) == ',' then
		out = out:sub(2)
	end
	return out
end

function Format.luck(n: number): string
	if n >= 1000 then
		return '1000x'
	elseif n >= 100 then
		return string.format('%.0fx', n)
	elseif n >= 10 then
		return string.format('%.1fx', n)
	end
	return string.format('%.2fx', n)
end

function Format.percent(p: number): string
	if p >= 0.1 then
		return string.format('%.0f%%', p * 100)
	elseif p >= 0.001 then
		return string.format('%.1f%%', p * 100)
	end
	return string.format('%.3f%%', p * 100)
end

function Format.time(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local m = math.floor(seconds / 60)
	local s = seconds % 60
	if m >= 60 then
		return string.format('%dh %dm', math.floor(m / 60), m % 60)
	end
	return string.format('%d:%02d', m, s)
end

return Format
