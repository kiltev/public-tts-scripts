local failures = 0

local CLASS_NAME = "Dawnbringer"
local PLAIN, POISONED = "Negative Trap", "Poisoned Trap"
local FLAT_URL, MODEL_URL = "https://example.com/flat", "https://example.com/model"
local POISON_URL = "https://raw.githubusercontent.com/kiltev/public-tts-scripts/main/assets/trapper-poison-3.unity3d"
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
  local card = FAKE_OBJECT({ _name = name, type = "Card", _pos = Vector(9, 1, 9) })
  function card.clearButtons() card._buttons = {} end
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
  load("return {" .. TRAP_SOURCE .. "}")()
end

local function click(card, isRightClick)
  resetCapture()
  local button = card.getButtons()[1]
  _G[button.click_function](card, "White", isRightClick)
  return CAPTURE.dataSpawned
end

local function describe(spawn)
  local parts = {}
  for _, condition in ipairs(spawn.data.LuaScriptState.conditions) do
    table.insert(parts, condition.name .. " " .. condition.value)
  end
  return table.concat(parts, ", ")
end

self = FAKE_OBJECT({ _name = "Envelope" })
local volley, resentment = createCard("Caustic Volley (19)"), createCard("Driven by Resentment (89)")
local spite, caltrops = createCard("Sanguine Spite (31)"), createCard("Tainted Caltrops")
local unrelated = createCard("Viper's Fangs (53)")
local cards = { volley, resentment, spite, caltrops, unrelated }
terrainBag = createTerrainBag()
loadEnvelope({}, cards)
local spawnMenu = registeredClass.info.spawn
local template = terrainBag._data.ContainedObjects[2]

check(registeredClass.name == CLASS_NAME and #spawnMenu == 2 and spawnMenu[1].name == "Existing"
  and spawnMenu[2].name == POISONED, "the quick menu gains only the poison trap and keeps the class's own spawns")
check(template.Nickname == POISONED and template.CustomAssetbundle.AssetbundleURL == POISON_URL
  and template.Tags[1] == "Terrain" and not template.Locked, "the poison design joins FHE's terrain bag")
check(#volley.getButtons() == 1 and #unrelated.getButtons() == 0, "only trap cards get a clickable spot")
check(volley.getButtons()[1].position[3] > 0 and resentment.getButtons()[1].position[3] < 0,
  "the spot sits on the half of the card that has the trap")
check(#click(volley, false) == 0, "a left click does nothing, as on summon cards")

local volleyTraps = click(volley, true)
check(#volleyTraps == 1 and describe(volleyTraps[1]) == "Damage 1, Poison 1", "Caustic Volley makes a damage 1 poison trap")
check(volleyTraps[1].position.x == 9 and volleyTraps[1].position.z == 9, "the trap spawns at the clicked card")
check(volleyTraps[1].data.CustomAssetbundle.AssetbundleURL == POISON_URL, "card traps use the poison design")
check(describe(click(resentment, true)[1]) == "Damage 3, Poison 1", "Driven by Resentment makes a damage 3 poison trap")

local spiteTraps = click(spite, true)
check(#spiteTraps == 2 and describe(spiteTraps[1]) == "Damage 4, Poison 1" and describe(spiteTraps[2]) == "Damage 4, Poison 1",
  "Sanguine Spite makes two damage 4 poison traps from one click")
check(spiteTraps[1].position.x == 8 and spiteTraps[2].position.x == 10, "two traps land side by side around the card")
check(describe(click(caltrops, true)[1]) == "Poison 1, Stun 1", "Tainted Caltrops makes a poison and stun trap without damage")

local drawn = createCard("Caustic Volley (19)")
onObjectSpawn(drawn)
check(#drawn.getButtons() == 1, "a card drawn later gets its spot")

loadEnvelope({}, cards)
check(#terrainBag._data.ContainedObjects == 2, "loading again does not duplicate the poison design")
check(#volley.getButtons() == 1, "loading again does not stack a second spot on the card")

io.write(failures == 0 and "ALL PASS\n" or failures .. " FAILURE(S)\n")
return failures
