local Map = {}
local CELL = 32
local ATLAS_CELL = 64
local ATLAS_FILE = "gametile-1-1-small.png"
local DOCUMENT_TYPE = "Zombie Runner Map v1"
local ATLAS_PROPERTY = "zombieRunnerAtlas"
local FULL_SIZE_LAYER = "Zombie Runner Full-size View"
local LIVE_TIMER_KEY = "zombieRunnerFullSizeTimer"

-- Stop the old live redraw if this script is reloaded in an existing session.
local legacyTimer = rawget(_G, LIVE_TIMER_KEY)
if legacyTimer then
  legacyTimer:stop()
  rawset(_G, LIVE_TIMER_KEY, nil)
end

-- Atlas rectangles are in zero-based atlas cells. Marker tiles are editor icons.
local layers = {
  { key = "terrain", name = "Terrain", brushes = {
    { glyph = "g", name = "Grass-topped ground", atlas = {1, 2, 1} },
    { glyph = "#", name = "Stone", atlas = {4, 3, 1} },
  } },
  { key = "objects", name = "Objects", brushes = {
    { glyph = "P", name = "Player spawn", marker = 0x437e9b, pattern = {
      "###.", "#..#", "###.", "#...", "#...",
    } },
    { glyph = "G", name = "Gravestone", atlas = {1, 3, 1}, size = 38 },
    { glyph = "B", name = "Boris", marker = 0x72598f, pattern = {
      "###.", "#..#", "###.", "#..#", "###.",
    } },
    { glyph = "T", name = "Tree", atlas = {8, 0, 2}, size = 98, bottom = 3 },
    { glyph = "t", name = "Blue tree", atlas = {12, 0, 2}, size = 98, bottom = 3 },
    { glyph = "f", name = "Flowers", atlas = {2, 0, 1}, size = 36 },
    { glyph = "b", name = "Grass tuft", atlas = {1, 1, 1}, size = 30 },
    { glyph = "k", name = "Pumpkin", atlas = {14, 2, 1}, size = 40, bottom = 1 },
    { glyph = "X", name = "Exit", marker = 0x9e483c, pattern = {
      "#..#", "#..#", ".##.", "#..#", "#..#",
    } },
  } },
}
local byKey = {}
for _, layer in ipairs(layers) do
  byKey[layer.key] = layer
  layer.glyphs = {}
  for _, brush in ipairs(layer.brushes) do
    layer.glyphs[brush.glyph] = brush
  end
end

local function validate(rows)
  local terrain, objects = rows.terrain, rows.objects
  assert(terrain and objects and #terrain > 0,
         "Expected non-empty [terrain] and [objects] layers.")
  local width, height = #terrain[1], #terrain
  assert(width > 0 and #objects == height,
         "Map layers must be rectangles of equal size.")
  local spawns, exits = 0, 0
  for y = 1, height do
    assert(#terrain[y] == width and #objects[y] == width,
           "Map layers must be rectangles of equal size.")
    for x = 1, width do
      local ground, object = terrain[y]:sub(x, x), objects[y]:sub(x, x)
      assert(ground == "." or byKey.terrain.glyphs[ground],
             ("Unknown terrain glyph %q at %d,%d."):format(ground, x - 1, y - 1))
      assert(object == "." or byKey.objects.glyphs[object],
             ("Unknown object glyph %q at %d,%d."):format(object, x - 1, y - 1))
      assert(ground == "." or object == ".",
             ("Object %q overlaps terrain at %d,%d."):format(object, x - 1, y - 1))
      if object == "P" then spawns = spawns + 1 end
      if object == "X" then exits = exits + 1 end
    end
  end
  assert(spawns == 1 and exits > 0, "Expected one spawn and at least one exit cell.")
  return width, height
end

local function parse(filename)
  local file <close> = assert(io.open(filename, "rb"))
  local input = assert(file:read("*a")):gsub("\r\n", "\n"):gsub("\r", "\n")
  local rows, current = {}, nil
  for line in input:gmatch("[^\n]+") do
    local key = line:match("^%[(%a+)%]$")
    if key and byKey[key] then
      assert(not rows[key], "Repeated " .. line .. ".")
      current = {}
      rows[key] = current
    else
      assert(current, "Expected a map layer before " .. line .. ".")
      current[#current + 1] = line
    end
  end
  local width, height = validate(rows)
  return rows, width, height
end

local function findAtlas(mapPath)
  local directory = app.fs.filePath(app.fs.normalizePath(mapPath))
  while true do
    local candidate = app.fs.joinPath(directory, ATLAS_FILE)
    if app.fs.isFile(candidate) then return candidate end
    local parent = app.fs.filePath(directory)
    if parent == directory then break end
    directory = parent
  end
end

local function loadAtlas(filename)
  assert(filename and app.fs.isFile(filename),
         "Could not find " .. ATLAS_FILE .. ". Choose it in the Atlas field when importing.")
  local source = Image{ fromFile = filename }
  assert(source and source.width >= 15 * ATLAS_CELL and source.height >= 4 * ATLAS_CELL,
         "Expected the Zombie Runner atlas " .. ATLAS_FILE .. ".")
  local palette
  if source.colorMode == ColorMode.INDEXED then
    palette = Palette{ fromFile = filename }
  else
    assert(source.colorMode == ColorMode.RGB, "Expected an RGB or indexed atlas.")
  end
  return source, palette
end

local function atlasImage(atlas, palette, column, row, cells, size)
  local image = Image(size, size, ColorMode.RGB)
  local transparent = atlas.spec.transparentColor
  local sourceSize = ATLAS_CELL * cells
  for pixel in image:pixels() do
    local color = atlas:getPixel(column * ATLAS_CELL + pixel.x * sourceSize // size,
                                 row * ATLAS_CELL + pixel.y * sourceSize // size)
    if not palette then
      pixel(color)
    elseif color ~= transparent then
      local ink = palette:getColor(color)
      pixel(app.pixelColor.rgba(ink.red, ink.green, ink.blue, ink.alpha))
    end
  end
  return image
end

local function brushImage(brush, atlas, palette)
  if brush.atlas then
    local column, row, cells = table.unpack(brush.atlas)
    return atlasImage(atlas, palette, column, row, cells, CELL)
  end
  local image = Image(CELL, CELL, ColorMode.RGB)
  local background = Color{
    r = (brush.marker >> 16) & 255, g = (brush.marker >> 8) & 255, b = brush.marker & 255,
  }
  local ink = Color{ r = 255, g = 240, b = 218 }
  local plate = Image(24, 26, ColorMode.RGB)
  plate:clear(background)
  image:drawImage(plate, Point(4, 3))
  for y, line in ipairs(brush.pattern) do
    for x = 1, #line do
      if line:sub(x, x) == "#" then
        for py = 0, 2 do
          for px = 0, 2 do
            image:drawPixel(10 + (x - 1) * 3 + px, 8 + (y - 1) * 3 + py, ink)
          end
        end
      end
    end
  end
  return image
end

function Map.import(filename, atlasPath)
  local rows, width, height = parse(filename)
  atlasPath = atlasPath or findAtlas(filename)
  local atlas, palette = loadAtlas(atlasPath)
  local sprite = Sprite(width * CELL, height * CELL, ColorMode.RGB)
  local blank = sprite.layers[1]
  local grid = Rectangle(0, 0, CELL, CELL)
  local ok, message = pcall(function()
    app.sprite = sprite
    app.transaction("Import Zombie Runner Map", function()
      sprite.gridBounds = grid
      sprite.data = DOCUMENT_TYPE
      sprite.properties[ATLAS_PROPERTY] = atlasPath
      for _, definition in ipairs(layers) do
        app.command.NewLayer{ name = definition.name, tilemap = true, gridBounds = grid,
                              ask = false, top = true }
        local layer = app.layer
        local tileset = layer.tileset
        tileset.name = definition.name
        local indices = {}
        for _, brush in ipairs(definition.brushes) do
          local tile = sprite:newTile(tileset)
          tile.image = brushImage(brush, atlas, palette)
          tile.data = brush.glyph .. " " .. brush.name
          indices[brush.glyph] = app.pixelColor.tile(tile.index, 0)
        end

        local image = Image(width, height, ColorMode.TILEMAP)
        for pixel in image:pixels() do
          local glyph = rows[definition.key][pixel.y + 1]:sub(pixel.x + 1, pixel.x + 1)
          pixel(indices[glyph] or 0)
        end
        sprite:newCel(layer, 1, image, Point(0, 0))
      end
      sprite:deleteLayer(blank)
    end)
  end)
  if not ok then
    sprite:close()
    error(message, 0)
  end
  return sprite
end

local function readLayer(layer, definition, width, height, preview)
  local tileset = layer.tileset
  local grid = tileset.grid
  assert(grid.tileSize == Size(CELL, CELL) and grid.origin == Point(0, 0),
         definition.name .. " must use a 32 x 32 grid with its origin at 0,0.")
  local cells = {}
  local cel = layer:cel(1)
  if cel then
    local position = cel.position
    assert(position.x % CELL == 0 and position.y % CELL == 0,
           definition.name .. " is offset from the map grid.")
    local startX, startY = position.x // CELL, position.y // CELL
    for pixel in cel.image:pixels() do
      local value = pixel()
      local index = app.pixelColor.tileI(value)
      if index ~= 0 then
        local x, y = startX + pixel.x, startY + pixel.y
        local onCanvas = x >= 0 and x < width and y >= 0 and y < height
        local tile = tileset:tile(index)
        local glyph = tile and tile.data:match("^(%S) ")
        local known = glyph and definition.glyphs[glyph]
        if not preview then
          assert(onCanvas, ("%s has a tile outside the canvas at %d,%d."):format(definition.name, x, y))
          assert(app.pixelColor.tileF(value) == 0,
                 ("%s has a flipped or rotated tile at %d,%d."):format(definition.name, x, y))
          assert(known, ("%s has an unknown brush at %d,%d."):format(definition.name, x, y))
        end
        if onCanvas and known then cells[y * width + x] = glyph end
      end
    end
  end
  local rows = {}
  for y = 0, height - 1 do
    local row = {}
    for x = 0, width - 1 do row[x + 1] = cells[y * width + x] or "." end
    rows[y + 1] = table.concat(row)
  end
  return rows
end

local function mapLayer(sprite, definition)
  local match
  for _, layer in ipairs(sprite.layers) do
    if layer.name == definition.name then
      assert(not match, "Repeated " .. definition.name .. " layer.")
      match = layer
    end
  end
  assert(match and match.isTilemap, "Expected the " .. definition.name .. " tilemap layer.")
  return match
end

local function mapRows(sprite, preview)
  assert(sprite and sprite.data == DOCUMENT_TYPE, "Open an imported Zombie Runner map.")
  assert(#sprite.frames == 1, "Expected a one-frame map.")
  assert(sprite.width % CELL == 0 and sprite.height % CELL == 0,
         "Canvas dimensions must be multiples of 32 pixels.")
  local width, height = sprite.width // CELL, sprite.height // CELL
  local rows = {}
  for _, definition in ipairs(layers) do
    rows[definition.key] = readLayer(mapLayer(sprite, definition), definition, width, height, preview)
  end
  return rows, width, height
end

function Map.serialize(sprite)
  local rows = mapRows(sprite)
  validate(rows)
  local sections = {}
  for _, definition in ipairs(layers) do
    sections[#sections + 1] = "[" .. definition.key .. "]\n" .. table.concat(rows[definition.key], "\n")
  end
  return table.concat(sections, "\n\n") .. "\n"
end

local function atlasFor(sprite, mapPath)
  if sprite then
    local embeddedPath = sprite.properties[ATLAS_PROPERTY]
    if embeddedPath and app.fs.isFile(embeddedPath) then return embeddedPath end
    local nearbyAtlas = findAtlas(sprite.filename)
    if nearbyAtlas then return nearbyAtlas end
  end
  return mapPath and findAtlas(mapPath) or nil
end

local function atlasStamps(atlas, palette)
  local cache = {}
  return function(column, row, cells, size)
    local key = table.concat({ column, row, cells, size }, ",")
    if not cache[key] then cache[key] = atlasImage(atlas, palette, column, row, cells, size) end
    return cache[key]
  end
end

local function objectStamp(brush, atlasStamp, x, y)
  local column, row, cells = table.unpack(brush.atlas)
  local size = brush.size
  return atlasStamp(column, row, cells, size),
         Point(x + CELL // 2 - size // 2, y + CELL - size + (brush.bottom or 0))
end

local function renderMap(sprite, atlasStamp, live)
  local rows, width, height = mapRows(sprite, live)
  if live and not mapLayer(sprite, byKey.terrain).isVisible then rows.terrain = {} end
  if live and not mapLayer(sprite, byKey.objects).isVisible then rows.objects = {} end
  local composite = Image(width * CELL, height * CELL, ColorMode.RGB)
  local markers = {}

  -- Match the terrain variants and vertical offset in GraveyardTerrain.
  for y, line in ipairs(rows.terrain) do
    for x = 1, width do
      local glyph = line:sub(x, x)
      if glyph ~= "." then
        local leftOpen = x == 1 or line:sub(x - 1, x - 1) == "."
        local rightOpen = x == width or line:sub(x + 1, x + 1) == "."
        local variant = leftOpen and 0 or (rightOpen and 2 or 1)
        local column = glyph == "g" and variant or variant + 3
        local row = glyph == "g" and 2 or (y - 1 < 10 and 3 or 4)
        composite:drawImage(atlasStamp(column, row, 1, CELL), Point((x - 1) * CELL, (y - 1) * CELL - 5))
      end
    end
  end

  local pumpkins = {}
  for y, line in ipairs(rows.objects) do
    for x = 1, width do
      local glyph = line:sub(x, x)
      local brush = byKey.objects.glyphs[glyph]
      if brush then
        if brush.atlas then
          local image, position = objectStamp(brush, atlasStamp, (x - 1) * CELL, (y - 1) * CELL)
          if glyph == "k" then
            pumpkins[#pumpkins + 1] = { image, position }
          else
            composite:drawImage(image, position)
          end
        else
          markers[glyph] = markers[glyph] or brushImage(brush)
          composite:drawImage(markers[glyph], Point((x - 1) * CELL, (y - 1) * CELL))
        end
      end
    end
  end
  for _, pumpkin in ipairs(pumpkins) do composite:drawImage(table.unpack(pumpkin)) end
  return composite
end

function Map.composite(sprite, atlasPath)
  local atlas, palette = loadAtlas(atlasPath or atlasFor(sprite))
  return renderMap(sprite, atlasStamps(atlas, palette))
end

local function fullSizeLayer(sprite)
  for _, layer in ipairs(sprite.layers) do
    if layer.isImage and not layer.isTilemap and layer.data == FULL_SIZE_LAYER then return layer end
  end
end

local function liveCelFits(sprite, cel)
  return cel and cel.position == Point(0, 0)
    and cel.image.width == sprite.width and cel.image.height == sprite.height
end

function Map.enableFullSize(sprite, atlasPath)
  local atlas, palette = loadAtlas(atlasPath or atlasFor(sprite))
  local image = renderMap(sprite, atlasStamps(atlas, palette), true)
  local terrain, objects = mapLayer(sprite, byKey.terrain), mapLayer(sprite, byKey.objects)
  local fullSize = fullSizeLayer(sprite)
  local cel = fullSize and fullSize:cel(1)
  local fits = liveCelFits(sprite, cel)
  local changed = not fits or not cel.image:isEqual(image)
  if changed or not fullSize.isVisible or terrain.opacity ~= 0 or objects.opacity ~= 0 then
    app.transaction("Show full-size map", function()
      if not fullSize then
        fullSize = sprite:newLayer()
        fullSize.name = "Full-size Map"
        fullSize.data = FULL_SIZE_LAYER
      end
      if not fits then
        sprite:newCel(fullSize, 1, image, Point(0, 0))
      elseif changed then
        cel.image = image
      end
      fullSize.isEditable = false
      fullSize.isVisible = true
      if terrain.opacity ~= 0 then
        fullSize.properties.terrainOpacity = terrain.opacity
        terrain.opacity = 0
      end
      if objects.opacity ~= 0 then
        fullSize.properties.objectsOpacity = objects.opacity
        objects.opacity = 0
      end
    end)
  end
  if app.sprite == sprite then app.layer = fullSize end
  app.refresh()
  return fullSize
end

function Map.editTiles(sprite)
  local fullSize = fullSizeLayer(sprite)
  if not fullSize then return end
  local terrain, objects = mapLayer(sprite, byKey.terrain), mapLayer(sprite, byKey.objects)
  if fullSize.isVisible or terrain.opacity == 0 or objects.opacity == 0 then
    app.transaction("Edit map tiles", function()
      fullSize.isVisible = false
      if terrain.opacity == 0 then terrain.opacity = fullSize.properties.terrainOpacity or 255 end
      if objects.opacity == 0 then objects.opacity = fullSize.properties.objectsOpacity or 255 end
    end)
  end
  if app.sprite == sprite and app.layer == fullSize then app.layer = objects end
  app.refresh()
end

local function placementPreview(brush, thumbnail, atlasStamp)
  local groundRow = brush and byKey.terrain.glyphs[brush.glyph] and 3 or 4
  if brush and brush.glyph == "#" then groundRow = 2 end
  local image = Image(CELL * 5, CELL * 5, ColorMode.RGB)
  local anchor = Rectangle(CELL * 2, CELL * 3, CELL, CELL)

  if atlasStamp then
    for row = groundRow, 5 do
      for column = 0, 4 do
        local variant = column == 0 and 0 or (column == 4 and 2 or 1)
        local grass = row == groundRow
        local stamp = atlasStamp(grass and variant or variant + 3, grass and 2 or 3, 1, CELL)
        image:drawImage(stamp, Point(column * CELL, row * CELL - 5))
      end
    end
  end

  if brush and brush.size and atlasStamp then
    local stamp, position = objectStamp(brush, atlasStamp, anchor.x, anchor.y)
    image:drawImage(stamp, position)
  elseif thumbnail and (not atlasStamp or brush.marker) then
    image:drawImage(thumbnail, Point(anchor.x, anchor.y))
  end
  return image, anchor
end

local function writeMap(filename, contents)
  local staged = filename .. ".zombie-runner.tmp"
  local backup = filename .. ".zombie-runner.bak"
  assert(not app.fs.isFile(staged) and not app.fs.isFile(backup),
         "A previous export left a .zombie-runner.tmp or .zombie-runner.bak file beside the map.")

  local file = assert(io.open(staged, "wb"))
  local written, writeError = file:write(contents)
  local closed, closeError = file:close()
  if not written or not closed then
    os.remove(staged)
    error(writeError or closeError, 0)
  end

  local hadOriginal = app.fs.isFile(filename)
  if hadOriginal then
    local moved, moveError = os.rename(filename, backup)
    if not moved then
      os.remove(staged)
      error(moveError, 0)
    end
  end
  local installed, installError = os.rename(staged, filename)
  if not installed then
    if hadOriginal and not os.rename(backup, filename) then
      error("Export failed. The original map is at " .. backup, 0)
    end
    os.remove(staged)
    error(installError, 0)
  end
  if hadOriginal then
    local removed, removeError = os.remove(backup)
    assert(removed, "Map exported, but the backup could not be removed. " .. (removeError or ""))
  end
end

function Map.export(sprite, filename)
  assert(app.fs.fileExtension(filename):lower() == "txt", "Choose a .txt map file.")
  writeMap(filename, Map.serialize(sprite))
end

local function showError(action, operation)
  local ok, message = pcall(operation)
  if not ok then
    app.alert{ title = action, text = tostring(message):gsub("^.-%.lua:%d+: ", "") }
  end
end

function Map.canExport()
  return app.sprite ~= nil and app.sprite.data == DOCUMENT_TYPE
end

function Map.showFullSize(preferences)
  showError("Full-size Map", function()
    local sprite = app.sprite
    assert(Map.canExport(), "Open an imported Zombie Runner map.")
    Map.enableFullSize(sprite, atlasFor(sprite, preferences.lastMap))
  end)
end

function Map.showEditTiles()
  showError("Edit Tiles", function()
    assert(Map.canExport(), "Open an imported Zombie Runner map.")
    Map.editTiles(app.sprite)
  end)
end

function Map.showGallery(preferences)
  showError("Glyph Gallery", function()
    local sprite = Map.canExport() and app.sprite or nil
    local atlasPath = atlasFor(sprite, preferences.lastMap)
    local atlas, palette
    if atlasPath or not sprite then atlas, palette = loadAtlas(atlasPath) end
    local atlasStamp = atlas and atlasStamps(atlas, palette)

    local cardWidth, cardHeight = 122, 54
    local previewX = 4 * cardWidth + 8
    local previewY = 44
    local previewSize = CELL * 5
    local canvasWidth, canvasHeight = previewX + previewSize + 8, 95 + 3 * cardHeight
    local cards = {}
    for section, definition in ipairs(layers) do
      local layer = sprite and mapLayer(sprite, definition)
      local tiles = {}
      if layer then
        for index = 1, #layer.tileset - 1 do
          local tile = layer.tileset:tile(index)
          local glyph = tile.data:match("^(%S) ")
          if glyph then tiles[glyph] = tile end
        end
      end
      for index, brush in ipairs(definition.brushes) do
        local tile = tiles[brush.glyph]
        cards[#cards + 1] = {
          glyph = brush.glyph, name = brush.name, layer = layer, tile = tile and tile.index,
          brush = brush,
          image = tile and tile.image or (atlas and brushImage(brush, atlas, palette)),
          bounds = Rectangle((index - 1) % 4 * cardWidth, (section == 1 and 19 or 95)
                             + (index - 1) // 4 * cardHeight, cardWidth, cardHeight),
        }
      end
    end
    cards[#cards + 1] = { glyph = ".", name = "Empty cell", tile = 0,
                         bounds = Rectangle(2 * cardWidth, 19, cardWidth, cardHeight) }

    local selected = cards[1]
    local foreground = sprite and app.pixelColor.tileI(app.fgTile)
    for _, card in ipairs(cards) do
      if card.glyph == "T" then selected = card end
      if foreground and foreground ~= 0 and card.layer == app.layer and card.tile == foreground then
        selected = card
        break
      end
    end
    local preview, anchor = placementPreview(selected.brush, selected.image, atlasStamp)
    local dialog = Dialog{ title = "Zombie Runner Glyph Gallery" }
    dialog:canvas{
      width = canvasWidth, height = canvasHeight,
      onpaint = function(event)
        local gc = event.context
        gc.color = Color{ r = 27, g = 30, b = 38 }
        gc:fillRect(Rectangle(0, 0, canvasWidth, canvasHeight))
        gc.color = Color{ r = 198, g = 205, b = 215 }
        gc:fillText("Terrain", 6, 4)
        gc:fillText("Objects", 6, 80)
        for _, card in ipairs(cards) do
          local x, y = card.bounds.x, card.bounds.y
          gc.color = card == selected and Color{ r = 56, g = 85, b = 91 }
            or Color{ r = 42, g = 46, b = 57 }
          gc:fillRect(Rectangle(x + 2, y + 2, cardWidth - 4, cardHeight - 4))
          gc.color = Color{ r = 31, g = 34, b = 41 }
          gc:fillRect(Rectangle(x + 8, y + 7, CELL, CELL))
          gc.color = Color{ r = 76, g = 84, b = 96 }
          gc:strokeRect(Rectangle(x + 7, y + 6, CELL + 2, CELL + 2))
          if card.image then gc:drawImage(card.image, x + 8, y + 7) end
          gc.color = Color{ r = 247, g = 205, b = 136 }
          gc:fillText(card.glyph, x + 47, y + 9)
          gc.color = Color{ r = 226, g = 230, b = 235 }
          local label = card.name == "Grass-topped ground" and "Grass ground" or card.name
          gc:fillText(label, x + 47, y + 25)
        end

        gc.color = Color{ r = 198, g = 205, b = 215 }
        gc:fillText("Placement preview", previewX, 4)
        gc.color = Color{ r = 247, g = 205, b = 136 }
        gc:fillText(selected.glyph .. "  " .. selected.name, previewX, 23)
        local checkerLight = Color{ r = 53, g = 58, b = 68 }
        local checkerDark = Color{ r = 47, g = 51, b = 60 }
        for y = 0, previewSize // 16 - 1 do
          for x = 0, previewSize // 16 - 1 do
            gc.color = (x + y) % 2 == 0 and checkerLight or checkerDark
            gc:fillRect(Rectangle(previewX + x * 16, previewY + y * 16, 16, 16))
          end
        end
        gc:drawImage(preview, previewX, previewY)
        gc.color = Color{ r = 247, g = 205, b = 136 }
        gc:strokeRect(Rectangle(previewX + anchor.x, previewY + anchor.y, anchor.width, anchor.height))
        gc:fillText("32 x 32 placement cell", previewX, previewY + previewSize + 8)
        gc.color = Color{ r = 198, g = 205, b = 215 }
        local brush = selected.brush
        local details
        if not brush then
          details = "Empty cell"
        elseif brush.marker then
          details = "Gameplay marker"
        elseif not atlasStamp then
          details = "Atlas unavailable"
        else
          local size = brush.size or CELL
          details = ("%d x %d artwork"):format(size, size)
        end
        gc:fillText(details, previewX, previewY + previewSize + 24)
      end,
      onmousedown = function(event)
        for _, card in ipairs(cards) do
          if card.bounds:contains(Point(event.x, event.y)) then
            selected = card
            preview, anchor = placementPreview(card.brush, card.image, atlasStamp)
            dialog:modify{ id = "brush", enabled = sprite ~= nil and card.tile ~= nil }
            dialog:repaint()
            break
          end
        end
      end,
    }
    dialog:newrow()
    dialog:button{ id = "brush", text = "Use Brush" }
    dialog:button{ id = "composite", text = "Open Composite" }
    dialog:button{ text = "Close" }
    dialog:modify{ id = "brush", enabled = sprite ~= nil and selected.tile ~= nil }
    dialog:modify{ id = "composite", enabled = sprite ~= nil and atlasPath ~= nil }
    dialog:show()
    if dialog.data.brush then
      Map.editTiles(sprite)
      if selected.layer then app.layer = selected.layer end
      app.fgTile = app.pixelColor.tile(selected.tile, 0)
      app.tool = "pencil"
      if app.site.tilemapMode == TilemapMode.PIXELS then app.command.ToggleTilesMode() end
      app.refresh()
    elseif dialog.data.composite then
      local image = Map.composite(sprite, atlasPath)
      local preview = Sprite(image.width, image.height, ColorMode.RGB)
      preview.cels[1].image = image
      preview.layers[1].name = "Composite"
      preview.filename = app.fs.fileTitle(sprite.filename) .. "-composite.aseprite"
      app.sprite = preview
      app.refresh()
    end
  end)
end

function Map.showImport(preferences)
  local dialog = Dialog{ title = "Import Zombie Runner Map" }
  dialog:file{ id = "map", label = "Map", filename = preferences.lastMap,
               filetypes = {"txt"}, entry = true }
  dialog:file{ id = "atlas", label = "Atlas (optional)", filetypes = {"png"}, entry = true }
  dialog:button{ id = "import", text = "Import", focus = true }
  dialog:button{ text = "Cancel" }
  dialog:show()
  local data = dialog.data
  if not data.import then return end
  showError("Import Zombie Runner Map", function()
    assert(data.map and data.map ~= "", "Choose a map file.")
    local atlas = data.atlas ~= "" and data.atlas or nil
    local sprite = Map.import(data.map, atlas)
    sprite.filename = app.fs.joinPath(app.fs.filePath(data.map),
                                     app.fs.fileTitle(data.map) .. ".aseprite")
    preferences.lastMap = data.map
    app.refresh()
  end)
end

function Map.showExport()
  local sprite = app.sprite
  local dialog = Dialog{ title = "Export Zombie Runner Map" }
  local suggested = app.fs.fileTitle(sprite.filename) .. "-edited.txt"
  local directory = app.fs.filePath(sprite.filename)
  dialog:file{ id = "map", label = "Map", filename = app.fs.joinPath(directory, suggested),
               filetypes = {"txt"}, open = false, save = true, entry = true }
  dialog:button{ id = "export", text = "Export", focus = true }
  dialog:button{ text = "Cancel" }
  dialog:show()
  local data = dialog.data
  if not data.export then return end
  showError("Export Zombie Runner Map", function()
    assert(data.map and data.map ~= "", "Choose a map file.")
    if app.fs.isFile(data.map) and app.alert{
      title = "Replace map?", text = data.map, buttons = { "Replace", "Cancel" },
    } ~= 1 then return end
    Map.export(sprite, data.map)
    app.alert{ title = "Zombie Runner Map", text = "Exported " .. data.map }
  end)
end

function init(plugin)
  local group = "zombie_runner_map_tools"
  plugin:newMenuGroup{ id = group, title = "Zombie Runner Map", group = "file_scripts" }
  plugin:newCommand{
    id = "ZombieRunnerImportMap", group = group, title = "Import Map",
    onclick = function() Map.showImport(plugin.preferences) end,
  }
  plugin:newCommand{
    id = "ZombieRunnerExportMap", group = group, title = "Export Map",
    onenabled = Map.canExport, onclick = Map.showExport,
  }
  plugin:newCommand{
    id = "ZombieRunnerGlyphGallery", group = group, title = "Glyph Gallery",
    onclick = function() Map.showGallery(plugin.preferences) end,
  }
  plugin:newCommand{
    id = "ZombieRunnerFullSizeMap", group = group, title = "Full-size Map",
    onenabled = Map.canExport, onclick = function() Map.showFullSize(plugin.preferences) end,
  }
  plugin:newCommand{
    id = "ZombieRunnerEditTiles", group = group, title = "Edit Tiles",
    onenabled = Map.canExport, onclick = Map.showEditTiles,
  }
end

return Map
