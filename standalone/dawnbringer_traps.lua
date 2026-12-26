local CLASS_NAME = "Dawnbringer"
local TRAP_NAME = "Poisoned Trap"
local BASE_TRAP_NAME = "Negative Trap"
local TERRAIN_BAG_GUID = "components.terrain"
local TERRAIN_TAG = "Terrain"

local ASSET_URL = "https://raw.githubusercontent.com/kiltev/public-tts-scripts/main/assets/"
local MODEL_URL = ASSET_URL .. "trapper-poison-3.unity3d"
local IMAGE_URL = ASSET_URL .. "trapper-poison-2.png"

local CARD_NUMBER_SUFFIX = "%s*%(%d+%)$"
local TRAP_SPACING = 2
local TRAP_DROP_HEIGHT = 1
local TRAP_ROTATION = { 0, 180, 0 }
local HIDDEN_POSITION = { 0, -4, 0 }

local BUTTON_HEIGHT_ABOVE_CARD = 0.05
local BUTTON_WIDTH = 650
local BUTTON_HEIGHT = 200
local BUTTON_COLOR = { 1, 1, 1, 0.01 }
local BUTTON_TOOLTIP = "Right click to create trap!"

local TRAP_CARDS = {
  ["Caustic Volley"] = {
    conditions = { { name = "Damage", value = 1 }, { name = "Poison", value = 1 } },
    buttonOffset = 1.05,
    trapCount = 1,
  },
  ["Driven by Resentment"] = {
    conditions = { { name = "Damage", value = 3 }, { name = "Poison", value = 1 } },
    buttonOffset = -0.64,
    trapCount = 1,
  },
  ["Sanguine Spite"] = {
    conditions = { { name = "Damage", value = 4 }, { name = "Poison", value = 1 } },
    buttonOffset = -0.64,
    trapCount = 2,
  },
  ["Tainted Caltrops"] = {
    conditions = { { name = "Poison", value = 1 }, { name = "Stun", value = 1 } },
    buttonOffset = 0.62,
    trapCount = 1,
  },
}

local MENU_ENTRY = {
  name = TRAP_NAME,
  type = "trap",
  conditions = { { name = "Poison", value = 1 } },
}

local function getTerrainBag()
  return getObjectFromGUID(TERRAIN_BAG_GUID)
end

local function getClassInfo()
  return Global.call("api_class_getClass", { CLASS_NAME })
end

local function hasLoaded(object)
  return not (object.spawning or object.loading_custom)
end

local function findByField(entries, field, value)
  for _, entry in ipairs(entries) do
    if entry[field] == value then
      return entry
    end
  end
  return nil
end

local function selectLastState(objectData)
  local selected = objectData
  for _, state in pairs(objectData.States or {}) do
    selected = state
  end
  selected.States = nil
  return selected
end

local function findTerrainData(name)
  local terrain = findByField(getTerrainBag().getData().ContainedObjects, "Nickname", name)
  return terrain and selectLastState(terrain)
end

local function findTrapCard(object)
  if object.type ~= "Card" then
    return nil
  end
  local cardName = object.getName():gsub(CARD_NUMBER_SUFFIX, "")
  return TRAP_CARDS[cardName]
end

local function spawnTraps(card, trapCard)
  local trapData = findTerrainData(TRAP_NAME)
  trapData.LuaScriptState = JSON.encode({ type = "trap", conditions = trapCard.conditions })
  for trapIndex = 1, trapCard.trapCount do
    local sideOffset = (trapIndex - (trapCard.trapCount + 1) / 2) * TRAP_SPACING
    spawnObjectData({
      data = trapData,
      position = card.getPosition() + Vector(sideOffset, TRAP_DROP_HEIGHT, 0),
      rotation = TRAP_ROTATION,
    })
  end
end

function onTrapButtonClick(card, _, isRightClick)
  if isRightClick then
    spawnTraps(card, findTrapCard(card))
  end
end

local function addTrapButton(card, trapCard)
  card.clearButtons()
  card.createButton({
    click_function = "onTrapButtonClick",
    function_owner = self,
    tooltip = BUTTON_TOOLTIP,
    color = BUTTON_COLOR,
    position = { 0, BUTTON_HEIGHT_ABOVE_CARD, trapCard.buttonOffset },
    width = BUTTON_WIDTH,
    height = BUTTON_HEIGHT,
  })
end

function onObjectSpawn(object)
  local trapCard = findTrapCard(object)
  if not trapCard then
    return
  end
  Wait.condition(function()
    if object ~= nil then
      addTrapButton(object, trapCard)
    end
  end, function() return object == nil or hasLoaded(object) end)
end

local function addTrapToClassMenu()
  local classInfo = getClassInfo()
  classInfo.spawn = classInfo.spawn or {}
  if findByField(classInfo.spawn, "name", TRAP_NAME) then
    return
  end
  table.insert(classInfo.spawn, MENU_ENTRY)
  Global.call("api_class_registerClass", { CLASS_NAME, classInfo })
end

local function createTrapData()
  local trapData = findTerrainData(BASE_TRAP_NAME)
  trapData.Nickname = TRAP_NAME
  trapData.Tags = {}
  trapData.Locked = true
  trapData.CustomAssetbundle.AssetbundleURL = MODEL_URL
  return trapData
end

local function storeInTerrainBag(trap)
  trap.addTag(TERRAIN_TAG)
  trap.setLock(false)
  getTerrainBag().putObject(trap)
end

local function addTrapToTerrainBag()
  if findTerrainData(TRAP_NAME) then
    return
  end
  spawnObjectData({
    data = createTrapData(),
    position = HIDDEN_POSITION,
    callback_function = function(trap)
      Wait.condition(function() storeInTerrainBag(trap) end, function() return hasLoaded(trap) end)
    end,
  })
end

local function isGameReady()
  return getTerrainBag() ~= nil and getClassInfo() ~= nil
end

local function setUp()
  for _, object in ipairs(getObjects()) do
    onObjectSpawn(object)
  end
  Global.call("api_component_registerOverlay", { { name = TRAP_NAME, image = IMAGE_URL } })
  addTrapToClassMenu()
  addTrapToTerrainBag()
end

function onLoad()
  Wait.condition(setUp, isGameReady)
end
