-- Appended to the map module when building the standalone Scripts menu entry.
if app.isUIAvailable then
  local dialog = Dialog{ title = "Zombie Runner Map" }
  dialog:button{ id = "import", text = "Import Map", focus = true }
  dialog:button{ id = "export", text = "Export Map" }
  dialog:button{ id = "gallery", text = "Glyph Gallery" }
  dialog:button{ id = "fullSize", text = "Full-size Map" }
  dialog:button{ id = "edit", text = "Edit Tiles" }
  dialog:button{ text = "Cancel" }
  dialog:modify{ id = "export", enabled = Map.canExport() }
  dialog:modify{ id = "fullSize", enabled = Map.canExport() }
  dialog:modify{ id = "edit", enabled = Map.canExport() }
  dialog:show()
  if dialog.data.import then Map.showImport(standalonePreferences) end
  if dialog.data.export then Map.showExport() end
  if dialog.data.gallery then Map.showGallery(standalonePreferences) end
  if dialog.data.fullSize then Map.showFullSize(standalonePreferences) end
  if dialog.data.edit then Map.showEditTiles() end
end

return Map
