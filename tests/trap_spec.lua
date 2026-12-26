local failures = 0

local CLASS_NAME = "Test Class"
local PLAIN, POISONED = "Negative Trap", "Poisoned Negative Trap"
local FLAT_URL, MODEL_URL = "https://example.com/flat", "https://example.com/model"
local POISON_URL = "https://raw.githubusercontent.com/kiltev/public-tts-scripts/main/assets/trapper-poison-2.unity3d"
local CARD_NAME = "Example Card (15)"
local terrainBag, registeredClass

function Vector(x, y, z)
  return setmetatable({ x = x, y = y, z = z }, { __add = function(left, right)
    return Vector(left.x + right.x, left.y + right.y, left.z + right.z)
  end })
end

JSON = { encode = function(value) return value end }

local function check(isTrue, behaviour)
  if isTrue then io.write("  ok:   " .. behaviour .. "\n") return end
  failures = failures + 1
  io.write("  FAIL: " .. behaviour .. "\n")
end

local function trapData(url)
  return { Name = "Custom_Assetbundle", Nickname = PLAIN, Tags = { "Terrain", "Locked Content" },
           CustomAssetbundle = { AssetbundleURL = url } }
end

local function createTerrainBag()
  local plain = trapData(FLAT_URL)
  plain.States = { [2] = trapData(MODEL_URL) }
  local bag = FAKE_OBJECT({ _data = { ContainedObjects = { plain } } })
  function bag.putObject(object) table.insert(bag._data.ContainedObjects, object._data) end
  return bag
end

local function createCard(name)
  local card = FAKE_OBJECT({ _name = name, type = "Card", _pos = Vector(9, 1, 9), menu = {} })
  function card.addContextMenuItem(label, action) table.insert(card.menu, { label = label, action = action }) end
  return card
end

local function answerApi(name, parameters)
  if name == "api_class_getClass" then return { abilities = {}, spawn = { { name = "Existing" } } } end
  if name == "api_class_registerClass" then registeredClass = { name = parameters[1], info = parameters[2] } end
end

local function spawnWithLock(parameters)
  local object = FAKE_OBJECT({ _data = parameters.data })
  function object.addTag(tag) table.insert(object._data.Tags, tag) end
  function object.setLock(isLocked) object._data.Locked = isLocked end
  table.insert(CAPTURE.dataSpawned, parameters)
  if parameters.callback_function then parameters.callback_function(object) end
end

local function loadEnvelope(figures, cards)
  resetCapture()
  PENDING_CONDITIONS, _G.WAIT_RUN = {}, true
  _G.OBJECTS_BY_TAG, _G.ALL_OBJECTS = { Character = figures }, cards
  _G.OBJECTS_BY_GUID = { ["components.terrain"] = terrainBag }
  Global.call, spawnObjectData = answerApi, spawnWithLock
  load("return {" .. TRAP_SOURCE:gsub("CLASS NAME", CLASS_NAME) .. "}")()
end

local function hasCondition(spawn, name, value)
  for _, condition in ipairs(spawn.data.LuaScriptState.conditions) do
    if condition.name == name and condition.value == value then return true end
  end
  return false
end

local function clickTrap(card, index)
  resetCapture()
  card.menu[index].action("White")
  return CAPTURE.dataSpawned[1]
end

local figure = FAKE_OBJECT({ _name = CLASS_NAME, _pos = Vector(1, 1, 1) })
local card, unrelated = createCard(CARD_NAME), createCard("Unrelated (20)")
terrainBag = createTerrainBag()
loadEnvelope({ figure }, { card, unrelated })
local spawnMenu = registeredClass.info.spawn
local poisonTemplate = terrainBag._data.ContainedObjects[2]

check(registeredClass.name == CLASS_NAME and #spawnMenu == 3 and spawnMenu[1].name == "Existing",
  "the quick menu gains two traps and keeps the class's own spawns")
check(spawnMenu[2].name == PLAIN and spawnMenu[3].name == POISONED, "the quick menu offers both designs")
check(poisonTemplate.Nickname == POISONED and poisonTemplate.CustomAssetbundle.AssetbundleURL == POISON_URL
  and poisonTemplate.Tags[1] == "Terrain" and not poisonTemplate.Locked, "the poison design joins FHE's terrain bag")
check(#card.menu == 2 and #unrelated.menu == 0, "only configured cards get trap menu items")

local plainTrap = clickTrap(card, 1)
check(plainTrap.data.CustomAssetbundle.AssetbundleURL == MODEL_URL, "a trap without poison uses Trapper's 3D model")
check(hasCondition(plainTrap, "Damage", 3) and #plainTrap.data.LuaScriptState.conditions == 1, "the trap carries the card's damage")
check(plainTrap.position.x == 1 and plainTrap.position.y == 4, "the trap spawns above the class figure")

local poisonTrap = clickTrap(card, 2)
check(poisonTrap.data.CustomAssetbundle.AssetbundleURL == POISON_URL, "a trap with poison uses the poison design")
check(hasCondition(poisonTrap, "Damage", 2) and hasCondition(poisonTrap, "Poison", 1)
  and hasCondition(poisonTrap, "Immobilize", 1), "the trap carries every condition from the card")

local drawn = createCard(CARD_NAME)
onObjectSpawn(drawn)
check(#drawn.menu == 2, "a card drawn later gets its trap menu items")

loadEnvelope({}, { card })
check(#terrainBag._data.ContainedObjects == 2, "loading again does not duplicate the poison design")
check(clickTrap(drawn, 1).position.x == 9, "without a figure the trap spawns above the card")

io.write(failures == 0 and "ALL PASS\n" or failures .. " FAILURE(S)\n")
return failures
