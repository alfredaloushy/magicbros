-- Aseprite is the paint master. Export the first layered pose for Blender UVs.
local root = assert(app.params['root'], 'Pass --script-param root=/path/to/art-animation')
local sprite = app.open(root .. '/source/characters/red-mage-idle-v4.aseprite')
local groups = {
  cape = {['Cape']=true},
  legs = {['Legs and boots']=true},
  body = {['Torso and arms']=true},
  head = {['Head and hat']=true, ['Hat tip']=true},
}
for name, visible in pairs(groups) do
  for _, layer in ipairs(sprite.layers) do
    layer.isVisible = visible[layer.name] == true
  end
  local image = Image(sprite.spec)
  image:drawSprite(sprite, 1)
  image:saveAs(root .. '/exports/characters/red-mage-pixel-rig-v1/textures/' .. name .. '.png')
end
sprite:close()
