-- Run from the project root with Aseprite -b --script tools/aseprite/round_trip_test.lua.
local Map = dofile(app.params.mapScript or "tools/aseprite/zombie_runner_map.lua")
local scratch = ".dart_tool"
app.fs.makeAllDirectories(scratch)
local workfile = app.fs.joinPath(scratch, "graveyard-aseprite-test.aseprite")
local output = app.fs.joinPath(scratch, "graveyard-aseprite-test.txt")

local function read(filename)
  local file <close> = assert(io.open(filename, "rb"))
  return assert(file:read("*a")):gsub("\r\n", "\n")
end

local commands = {}
init({
  newMenuGroup = function() end,
  newCommand = function(_, command) commands[command.id] = command end,
  preferences = {},
})

local source = "assets/maps/graveyard.txt"
local original = read(source)
local sprite = Map.import(source)
assert(commands.ZombieRunnerExportMap.onenabled())
assert(commands.ZombieRunnerGlyphGallery)
assert(sprite.width == 80 * 32 and sprite.height == 30 * 32)
assert(Map.serialize(sprite) == original, "Import changed the map rows.")
sprite:saveAs(workfile)
sprite:close()

sprite = assert(app.open(workfile))
local composite = Map.composite(sprite)
assert(composite.width == sprite.width and composite.height == sprite.height)
local treeAboveCell = Image(composite, Rectangle(0, 129, 96, 63))
assert(not treeAboveCell:isEmpty(), "The composite should draw the tree above its anchor cell.")
assert(composite:saveAs(app.fs.joinPath(scratch, "graveyard-aseprite-composite.png")))
Map.export(sprite, output)
assert(read(output) == original, "Saving and reopening changed the map rows.")

local objects = sprite.layers[2]
assert(objects.name == "Objects")
local display = Map.enableFullSize(sprite)
assert(not display.isEditable and objects.isVisible and objects.opacity == 0)
assert(display:cel(1).image:isEqual(composite))
Map.editTiles(sprite)
assert(not display.isVisible and objects.opacity == 255 and app.layer == objects)
local beforePaint = sprite.undoHistory.undoSteps
app.fgTile = app.pixelColor.tile(4, 0) -- T in the imported object tileset.
app.useTool{ tool = "pencil", layer = objects, tilemapMode = TilemapMode.TILES,
             points = { Point(7 * 32 + 16, 6 * 32 + 16) } }
local stamped = original:gsub("PGB%.", "PGBT", 1)
assert(Map.serialize(sprite) == stamped, "One click must place one tree glyph.")
assert(sprite.undoHistory.undoSteps == beforePaint + 1)
app.undo()
assert(Map.serialize(sprite) == original)
app.redo()
assert(Map.serialize(sprite) == stamped)
assert(Map.enableFullSize(sprite) == display)
assert(display:cel(1).image:isEqual(Map.composite(sprite)))
Map.editTiles(sprite)
app.fgTile = 0
app.useTool{ tool = "pencil", layer = objects, tilemapMode = TilemapMode.TILES,
             points = { Point(7 * 32 + 16, 6 * 32 + 16) } }
assert(Map.serialize(sprite) == original)

local cel = objects:cel(1)
local image = cel.image:clone()
local offsetX, offsetY = cel.position.x // 32, cel.position.y // 32
local gx, gy = 5 - offsetX, 6 - offsetY
local grave = image:getPixel(gx, gy)
local index = app.pixelColor.tileI(grave)
assert(objects.tileset:tile(index).data == "G Gravestone")

-- The spawn at column 4 makes this an invalid export. Keep the previous file.
image:drawPixel(gx - 1, gy, 0)
cel.image = image
local accepted, message = pcall(Map.export, sprite, output)
assert(not accepted and message:find("Expected one spawn", 1, true))
assert(read(output) == original)

image:drawPixel(gx - 1, gy, app.pixelColor.tile(1, 0))
image:drawPixel(gx, gy, 0)
image:drawPixel(gx + 2, gy, grave)
cel.image = image
Map.export(sprite, output)
local expected, changes = original:gsub("PGB%.", "P.BG", 1)
assert(changes == 1 and read(output) == expected, "Moving the grave changed unexpected cells.")
sprite:saveCopyAs(app.fs.joinPath(scratch, "graveyard-aseprite-preview.png"))
sprite:close()
print("Zombie Runner Aseprite round trip passed")
