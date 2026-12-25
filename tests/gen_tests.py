import re
import pathlib

root = pathlib.Path('src/shared')
modules = [
    ('Config.Rarities', 'Config/Rarities.luau'),
    ('Config.Mutations', 'Config/Mutations.luau'),
    ('Config.Launchers', 'Config/Launchers.luau'),
    ('Config.Parts', 'Config/Parts.luau'),
    ('Config.Pets', 'Config/Pets.luau'),
    ('Config.World', 'Config/World.luau'),
    ('Config.Shop', 'Config/Shop.luau'),
    ('Config.Live', 'Config/Live.luau'),
    ('Config.Theme', 'Config/Theme.luau'),
    ('Config.Audio', 'Config/Audio.luau'),
    ('Config.Extras', 'Config/Extras.luau'),
    ('Format', 'Format.luau'),
    ('Formula', 'Formula.luau'),
]

preamble = """local __M = {}
local __CONFIG = {}
local __require = function(name)
\tif __M[name] then return __M[name] end
\terror('missing module ' .. tostring(name))
end
local function define(name, fn)
\tlocal result = fn()
\t__M[name] = result
\tlocal short = string.match(name, '%.([%w_]+)$')
\tif short then __CONFIG[short] = result end
\treturn result
end
local Color3 = { fromRGB = function(r, g, b) return { r = r, g = g, b = b, Lerp = function(self) return self end } end }
local function EnumFactory()
\treturn setmetatable({}, { __index = function(t, k) return setmetatable({}, { __index = function(_, k2) return k .. '.' .. k2 end }) end })
end
local Enum = EnumFactory()
local Vector3 = { new = function(x, y, z) return { X = x or 0, Y = y or 0, Z = z or 0 } end }
"""

out = [preamble]
for name, rel in modules:
    src = (root / rel).read_text()
    src = src.replace('--!strict', '')
    src = src.replace('local Config = script.Parent.Config', 'local Config = __CONFIG')
    src = re.sub(r'require\(Config\.(\w+)\)', r'__require("Config.\1")', src)
    out.append("define('%s', function()\n%s\nend)\n" % (name, src))

out.append(pathlib.Path('tests/cases.luau').read_text())
pathlib.Path('build').mkdir(exist_ok=True)
pathlib.Path('build/tests.lua').write_text('\n'.join(out))
print('generated build/tests.lua')
