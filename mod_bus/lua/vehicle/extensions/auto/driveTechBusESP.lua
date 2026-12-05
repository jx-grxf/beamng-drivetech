-- DriveTech Bus ESP: loads the bus stability controller into every Wentward bus.
--
-- Loaded automatically for every vehicle (lua/vehicle/extensions/auto). Only vehicles
-- whose model starts with "citybus" (stock DT40L and all buses of the Wentward Pack)
-- get the controller, so no jbeam part is needed per bus variant.
-- The global "driveTechBus" is the API for the UI app and the key bindings.

local M = {}

local CONTROLLER_FILE = "driveTechBus/esp"
local CONTROLLER_NAME = "driveTechBusESP"
local SETTINGS_FILE = "settings/driveTechBus.json"

local esp = nil

local function getModelKey()
  local cfg = v and v.config
  local key = cfg and (cfg.model or cfg.mainPartName)
  if not key and v and v.data and v.data.information then
    key = v.data.information.model
  end
  return key or ""
end

local function readSettings()
  local ok, data = pcall(jsonReadFile, SETTINGS_FILE)
  return (ok and type(data) == "table") and data or {}
end

local function writeSettings(changes)
  local data = readSettings()
  for k, val in pairs(changes) do
    data[k] = val
  end
  pcall(jsonWriteFile, SETTINGS_FILE, data, true)
end

local function message(text)
  guihooks.message("DriveTech Bus: " .. text, 3, "vehicle.driveTechBus.esp")
end

-- Public API -------------------------------------------------------------------------

function M.toggleASR()
  if not esp then
    return
  end
  local enabled = esp.toggleASR()
  message(enabled and "ASR on" or "ASR OFF")
end

function M.toggleESP()
  if not esp then
    return
  end
  local enabled = esp.toggleESP()
  message(enabled and "ESP on" or "ESP OFF")
end

function M.setASR(enabled)
  if esp then
    esp.setASR(enabled)
  end
end

function M.toggleRetarderPedal()
  if not esp then
    return
  end
  local enabled = not esp.getState().retarderPedal
  esp.setRetarderPedal(enabled)
  writeSettings({retarderPedal = enabled})
  message(enabled and "Retarder on the brake pedal" or "Retarder on the keys only")
end

function M.changeRetarderStage(step)
  if esp then
    esp.changeRetarderStage(step)
  end
end

function M.retarderOff()
  if esp then
    esp.retarderOff()
  end
end

function M.getState()
  return esp and esp.getState() or nil
end

-- Lifecycle --------------------------------------------------------------------------

local function onExtensionLoaded()
  if not getModelKey():lower():find("^citybus") then
    return
  end
  esp = controller.getController(CONTROLLER_NAME)
  if not esp then
    local settings = readSettings()
    local data = {}
    if settings.retarderPedal ~= nil then
      data.retarderPedal = settings.retarderPedal and true or false
    end
    esp = controller.loadControllerExternal(CONTROLLER_FILE, CONTROLLER_NAME, data)
  end
  if not esp then
    log("E", "driveTechBus", "ESP controller could not be loaded")
    return
  end
  rawset(_G, "driveTechBus", M)
end

M.onExtensionLoaded = onExtensionLoaded

return M
