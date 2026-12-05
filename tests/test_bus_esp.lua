-- DriveTech Bus ESP scenario tests. Run with: python tests/run_tests.py
-- A small kinematic bus (3 axles: steered front, driven middle, tag axle) stands in for
-- the BeamNG vehicle: the tests set heading, yaw rate, velocity and steering per frame.

local tests = {}
local function test(name, fn) table.insert(tests, {name = name, fn = fn}) end
local function check(cond, msg)
  if not cond then error(msg or "check failed", 2) end
end

if not table.clear then
  table.clear = function(t) for k in pairs(t) do t[k] = nil end end
end

-- vec3 ------------------------------------------------------------------------------
local vmt = {}
vmt.__index = vmt
local function vec3(x, y, z) return setmetatable({x = x or 0, y = y or 0, z = z or 0}, vmt) end
vmt.__add = function(a, b) return vec3(a.x + b.x, a.y + b.y, a.z + b.z) end
vmt.__sub = function(a, b) return vec3(a.x - b.x, a.y - b.y, a.z - b.z) end
vmt.__mul = function(a, s)
  if type(a) == "number" then a, s = s, a end
  return vec3(a.x * s, a.y * s, a.z * s)
end
function vmt:dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end
function vmt:cross(b) return vec3(self.y * b.z - self.z * b.y, self.z * b.x - self.x * b.z, self.x * b.y - self.y * b.x) end

-- bus model ---------------------------------------------------------------------------
local bus
local DT = 1 / 60
local WHEELS = {
  {name = "FL", x = 6.0, y = 1.05, front = true}, {name = "FR", x = 6.0, y = -1.05, front = true},
  {name = "RL1", x = 0.0, y = 0.95, driven = true}, {name = "RR1", x = 0.0, y = -0.95, driven = true},
  {name = "RL2", x = -1.4, y = 0.95}, {name = "RR2", x = -1.4, y = -0.95},
}

local function axes()
  local c, s = math.cos(bus.heading), math.sin(bus.heading)
  return vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)
end

local function setup(opts)
  opts = opts or {}
  bus = {heading = 0, yawRate = 0, vx = 0, vy = 0, steer = 0, nodes = {}, logs = {}, files = {}}
  _G.log = function(level, tag, msg) table.insert(bus.logs, {level = level, msg = msg}) end
  _G.guihooks = {message = function(text) bus.lastMessage = text end}
  _G.jsonReadFile = function(name) return bus.files[name] end
  _G.jsonWriteFile = function(name, data) bus.files[name] = data return true end
  if opts.settings then bus.files["settings/driveTechBus.json"] = opts.settings end
  _G.v = {config = {mainPartName = opts.model or "citybus2"}}
  _G.electrics = {values = {wheelspeed = 0, gearIndex = 1}}
  _G.input = {throttle = 0, brake = 0}

  local wheelsTable = {}
  for i, w in ipairs(WHEELS) do
    local n1, n2 = 2 * i, 2 * i + 1
    wheelsTable[i - 1] = {
      name = w.name, node1 = n1, node2 = n2, brakeTorque = 20000, desiredBrakingTorque = 0,
      desiredMainBrakingTorque = 0, angularVelocity = 0, wheelDir = 1, radius = 0.5,
      isPropulsed = w.driven or false, isBroken = false, model = w
    }
  end
  bus.wheels = wheelsTable
  _G.wheels = {wheels = wheelsTable}

  _G.obj = {
    getDirectionVector = function() local f = axes() return f end,
    getDirectionVectorUp = function() local _, _, u = axes() return u end,
    getVelocity = function() local f, l = axes() return f * bus.vx + l * bus.vy end,
    getNodePosition = function(_, id)
      local f, l = axes()
      for _, wd in pairs(wheelsTable) do
        if wd.node1 == id or wd.node2 == id then
          local m = wd.model
          local center = f * m.x + l * m.y
          local d = m.front and bus.steer or 0
          local axle = l * math.cos(d) - f * math.sin(d)
          return center + axle * (id == wd.node1 and -0.15 or 0.15)
        end
      end
      return vec3()
    end
  }

  local controllers = {}
  if opts.stockEsc then
    controllers.esc = {modes = {}, setESCMode = function(key) table.insert(controllers.esc.modes, key) end}
    controllers.yawControl = {setParameters = function(p) controllers.yawControl.last = p end}
  end
  local devices = {}
  if opts.packRetarder then
    devices.retarder = {retarderTemp = 0, maxTemp = 500, setMode = function() end}
    local pack = {state = 0}
    pack.retarderUp = function() pack.state = math.min(pack.state + 1, 6) end
    pack.retarderDown = function() pack.state = math.max(pack.state - 1, 0) end
    controllers.retarder = pack
  end
  bus.controllers = controllers
  bus.devices = devices
  _G.powertrain = {getDevice = function(name) return devices[name] end}
  _G.controller = {
    getController = function(name) return controllers[name] end,
    loadControllerExternal = function(file, name, data)
      local c = dofile(MOD_BUS_ROOT .. "/lua/vehicle/controller/" .. file .. ".lua")
      c.name = name
      c.init(data or {})
      if c.initLastStage then c.initLastStage(data) end
      controllers[name] = c
      return c
    end
  }
  _G.driveTechBus = nil

  local ext = dofile(MOD_BUS_ROOT .. "/lua/vehicle/extensions/auto/driveTechBusESP.lua")
  ext.onExtensionLoaded()
  bus.esp = controllers.driveTechBusESP
  return bus
end

-- drives n frames: heading follows the yaw rate, wheels roll at the given speed
local function drive(n, o)
  o = o or {}
  for _ = 1, n do
    bus.vx, bus.vy = o.vx or bus.vx, o.vy or 0
    bus.steer = o.steer or 0
    bus.heading = bus.heading + (o.yaw or 0) * DT
    electrics.values.wheelspeed = bus.vx
    input.throttle, input.brake = o.throttle or 0, o.brake or 0
    for _, wd in pairs(bus.wheels) do
      local spin = (wd.isPropulsed and o.spin) and o.spin(wd) or 0
      wd.angularVelocity = (bus.vx + spin) / wd.radius
    end
    bus.esp.updateGFX(DT)
    -- one physics step with the service brake the driver asks for
    for _, wd in pairs(bus.wheels) do
      wd.desiredMainBrakingTorque = wd.brakeTorque * (o.brake or 0)
      wd.desiredBrakingTorque = math.max(wd.desiredMainBrakingTorque, (o.parking or 0) * wd.brakeTorque)
    end
    bus.esp.updateWheelsIntermediate(DT / 33)
  end
end

local function torque(name)
  for _, wd in pairs(bus.wheels) do
    if wd.name == name then return wd.desiredBrakingTorque end
  end
end

local function errors()
  local r = {}
  for _, l in ipairs(bus.logs) do if l.level == "E" then table.insert(r, l.msg) end end
  return r
end

-------------------------------------------------------------------------------

test("loads on a Wentward bus and registers the API", function()
  setup()
  drive(5, {vx = 10})
  check(bus.esp ~= nil, "controller not loaded")
  check(driveTechBus ~= nil, "global API missing")
  check(#errors() == 0, table.concat(errors(), "; "))
  check(electrics.values.dtbActive == 1, "app data missing")
end)

test("stays out of cars", function()
  setup({model = "etk800"})
  check(bus.esp == nil, "loaded into a car")
  check(driveTechBus == nil, "API registered for a car")
end)

test("measures geometry: wheelbase between front and the rear axle group", function()
  setup()
  drive(2, {vx = 5})
  local s = bus.esp.getState()
  check(s.wheels == 6, "wheels: " .. s.wheels)
  check(math.abs(s.wheelbase - 6.7) < 0.01, "wheelbase " .. s.wheelbase)
end)

test("straight driving: no intervention, throttle untouched", function()
  setup()
  drive(60, {vx = 14, throttle = 1})
  check(electrics.values.throttleOverride == nil, "throttle overridden")
  check(electrics.values.dtbEsp == 0 and electrics.values.dtbAsr == 0 and electrics.values.dtbRsc == 0, "flagged an intervention")
  for _, wd in pairs(bus.wheels) do check(wd.desiredBrakingTorque == 0, "brake on " .. wd.name) end
end)

test("steady corner within the grip: no intervention", function()
  setup()
  -- 30 km/h, 1.5 deg wheel angle: reference yaw ~ vx*delta/L
  local vx, steer = 8.3, math.rad(1.5)
  local ref = vx * steer / (6.7 * (1 + vx * vx / (22 * 22)))
  drive(60, {vx = vx, steer = steer, yaw = ref})
  check(electrics.values.dtbEsp == 0, "ESP fired in a normal corner")
  check(math.abs(electrics.values.dtbYawRate - ref) < 0.01, "yaw rate measured wrong: " .. electrics.values.dtbYawRate)
end)

test("normal corner with some measurement noise: no ESP", function()
  setup()
  local vx, steer = 8.6, math.rad(2.6)
  local ref = vx * steer / (6.7 * (1 + vx * vx / (22 * 22)))
  for i = 1, 300 do
    local noise = (i % 2 == 0 and 1 or -1) * 0.03
    drive(1, {vx = vx, steer = steer, yaw = ref * 1.5 + noise, vy = 0.45})
  end
  check(electrics.values.dtbInterventions == 0, "interventions: " .. electrics.values.dtbInterventions)
end)

test("oversteer to the left brakes the outer (right) front wheel", function()
  setup()
  -- 25 km/h keeps the lateral acceleration below the RSC threshold
  drive(60, {vx = 7, steer = math.rad(1), yaw = 0.45, vy = 0.8})
  check(electrics.values.dtbEsp == 1, "ESP did not react")
  check(torque("FR") > 5000, "outer front not braked: " .. torque("FR"))
  check(torque("FL") == 0, "inner front braked")
end)

test("oversteer to the right brakes the left front wheel", function()
  setup()
  drive(60, {vx = 7, steer = math.rad(-1), yaw = -0.45, vy = -0.8})
  check(torque("FL") > 5000, "left front not braked")
  check(torque("FR") == 0, "right front braked")
end)

test("understeer brakes the inner rear wheels and cuts throttle", function()
  setup()
  drive(60, {vx = 14, steer = math.rad(20), yaw = 0.02, throttle = 1})
  check(electrics.values.dtbEsp == 1, "understeer not detected")
  check(torque("RL1") > 0 and torque("RR1") == 0, "wrong rear wheel")
  check(torque("FL") == 0 and torque("FR") == 0, "front wheels braked on understeer")
  check(electrics.values.throttleOverride ~= nil and electrics.values.throttleOverride < 1, "throttle not reduced")
end)

test("rollover protection: high lateral acceleration cuts throttle and brakes outside", function()
  setup()
  -- 60 km/h on a 46 m radius: ay = v^2/r = 6 m/s^2, the yaw rate matches the steering
  local vx, r = 16.7, 46
  local yaw = vx / r
  local steer = yaw * 6.7 * (1 + vx * vx / (22 * 22)) / vx
  drive(60, {vx = vx, steer = steer, yaw = yaw, throttle = 1})
  check(electrics.values.dtbRsc == 1, "RSC did not react at " .. electrics.values.dtbLatAcc)
  check(torque("FR") > 0, "outer front not braked")
  check(electrics.values.throttleOverride ~= nil and electrics.values.throttleOverride < 0.5, "throttle not cut")
end)

test("below the RSC threshold nothing happens", function()
  setup()
  local vx, r = 13.9, 70 -- 50 km/h: 2.8 m/s^2
  local yaw = vx / r
  local steer = yaw * 6.7 * (1 + vx * vx / (22 * 22)) / vx
  drive(60, {vx = vx, steer = steer, yaw = yaw, throttle = 0.5})
  check(electrics.values.dtbRsc == 0, "RSC too early")
end)

test("ASR: spinning drive wheels reduce the throttle", function()
  setup()
  drive(60, {vx = 2, throttle = 1, spin = function() return 3 end})
  check(electrics.values.dtbAsr == 1, "ASR inactive")
  check(electrics.values.throttleOverride ~= nil and electrics.values.throttleOverride < 0.9, "throttle not limited")
end)

test("ASR: split-mu brakes only the spinning wheel", function()
  setup()
  drive(30, {vx = 2, throttle = 1, spin = function(wd) return wd.name == "RL1" and 4 or 0 end})
  check(torque("RL1") > 0, "spinning wheel not braked")
  check(torque("RR1") == 0, "gripping wheel braked")
end)

test("ESP off: no yaw or rollover intervention, lamp shows ESP OFF", function()
  setup()
  driveTechBus.toggleESP()
  drive(60, {vx = 7, steer = math.rad(1), yaw = 0.45, vy = 0.8})
  check(electrics.values.dtbEsp == 0 and electrics.values.dtbRsc == 0, "still intervening")
  check(torque("FR") == 0, "still braking")
  check(electrics.values.dtbEspOff == 1, "ESP off not shown")
  check(bus.lastMessage:find("ESP OFF"), "no message")
end)

test("ASR off: no throttle limit, ESP lamp shows ASR OFF", function()
  setup()
  driveTechBus.toggleASR()
  drive(60, {vx = 2, throttle = 1, spin = function() return 3 end})
  check(electrics.values.throttleOverride == nil, "throttle still limited")
  check(electrics.values.dtbAsrOff == 1, "ASR off not shown")
  check(bus.lastMessage:find("ASR OFF"), "no message")
end)

test("throttle override is released after the intervention", function()
  setup()
  drive(30, {vx = 2, throttle = 1, spin = function() return 3 end})
  drive(120, {vx = 5, throttle = 1})
  check(electrics.values.throttleOverride == nil, "override left behind")
end)

test("retarder pedal: first pedal zone is retarder only", function()
  setup({packRetarder = true})
  drive(10, {vx = 14, brake = 0.15})
  local stage = bus.controllers.retarder.state
  check(stage >= 1 and stage <= 3, "retarder stage " .. stage)
  check(torque("FL") == 0, "service brake in the retarder zone: " .. torque("FL"))
end)

test("retarder pedal: deeper pedal adds the service brake, full pedal is full brake", function()
  setup({packRetarder = true})
  drive(5, {vx = 14, brake = 0.625})
  -- (0.625 - 0.3) / 0.7 of the brake torque
  check(math.abs(torque("FL") - 20000 * 0.325 / 0.7) < 1, "blend wrong: " .. torque("FL"))
  check(bus.controllers.retarder.state == 6, "retarder not at full")
  drive(5, {vx = 14, brake = 1})
  check(math.abs(torque("FL") - 20000) < 1, "full pedal not full brake")
end)

test("retarder pedal: at walking pace the service brake works normally", function()
  setup({packRetarder = true})
  drive(5, {vx = 1, brake = 0.2})
  check(math.abs(torque("FL") - 4000) < 1, "low speed brake reduced: " .. torque("FL"))
end)

test("retarder pedal can be switched off and is remembered", function()
  setup({packRetarder = true})
  driveTechBus.toggleRetarderPedal()
  drive(5, {vx = 14, brake = 0.15})
  check(math.abs(torque("FL") - 3000) < 1, "service brake still blended")
  check(bus.files["settings/driveTechBus.json"].retarderPedal == false, "setting not saved")
  setup({packRetarder = true, settings = {retarderPedal = false}})
  check(bus.esp.getState().retarderPedal == false, "setting not loaded")
end)

test("retarder released while ESP intervenes", function()
  setup({packRetarder = true})
  driveTechBus.changeRetarderStage(1)
  driveTechBus.changeRetarderStage(1)
  drive(2, {vx = 12})
  check(bus.controllers.retarder.state == 2, "manual stage not set")
  drive(30, {vx = 12, steer = math.rad(1), yaw = 0.45, vy = 1.4})
  check(bus.controllers.retarder.state == 0, "retarder active during ESP")
  check(electrics.values.dtbRetarderBlocked == 1, "block not shown")
  drive(90, {vx = 12})
  check(bus.controllers.retarder.state == 2, "manual stage not restored")
end)

test("retarder key bindings still work through the hook", function()
  setup({packRetarder = true})
  bus.controllers.retarder.retarderUp()
  bus.controllers.retarder.retarderUp()
  bus.controllers.retarder.retarderUp()
  drive(2, {vx = 12})
  check(electrics.values.dtbRetarderStage == 3, "stage " .. tostring(electrics.values.dtbRetarderStage))
  driveTechBus.retarderOff()
  drive(1, {vx = 12})
  check(bus.controllers.retarder.state == 0, "retarder not off")
end)

test("hooking the pack retarder twice does not recurse (crash seen in game)", function()
  setup({packRetarder = true})
  bus.esp.initLastStage()
  bus.esp.initLastStage()
  bus.controllers.retarder.retarderUp()
  driveTechBus.changeRetarderStage(1)
  drive(2, {vx = 12})
  check(bus.controllers.retarder.state == 2, "stage " .. bus.controllers.retarder.state)
end)

test("parking brake is not weakened by the pedal blending", function()
  setup({packRetarder = true})
  drive(5, {vx = 14, brake = 0.1, parking = 1})
  check(torque("FL") == 20000, "parking brake reduced: " .. torque("FL"))
end)

test("stock ESC and CMU yaw control are switched off", function()
  setup({stockEsc = true})
  check(bus.controllers.esc.modes[1] == "ESC Off", "legacy ESC not disabled")
  check(bus.controllers.yawControl.last.isEnabled == false, "CMU yaw control not disabled")
end)

test("reverse and standstill: no intervention", function()
  setup()
  electrics.values.gearIndex = -1
  drive(30, {vx = -3, steer = math.rad(10), yaw = 0.6})
  check(electrics.values.dtbEsp == 0 and electrics.values.dtbRsc == 0, "intervened in reverse")
end)

-------------------------------------------------------------------------------

local passed, failed = 0, 0
for _, t in ipairs(tests) do
  local ok, err = pcall(t.fn)
  if ok then
    passed = passed + 1
    print("PASS  " .. t.name)
  else
    failed = failed + 1
    print("FAIL  " .. t.name .. "\n      " .. tostring(err))
  end
end
print(string.format("\n%d passed, %d failed", passed, failed))
return failed
