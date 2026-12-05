-- DriveTech Bus ESP: electronic stability for the Wentward buses, modelled on the
-- systems in real city buses (Knorr-Bremse / WABCO ESC with ASR and RSC).
--
--   * Yaw control: compares the measured yaw rate with the yaw rate the driver asks
--     for (single-track model from the real front wheel angle) and brakes single
--     wheels: the outer front wheel against oversteer, the inner rear wheel against
--     understeer.
--   * Rollover protection (RSC): a bus tips long before it slides. Above a lateral
--     acceleration threshold the engine torque is cut and the outer front wheel braked.
--   * ASR: drive wheel slip against the true ground speed. Engine torque is reduced,
--     a single spinning wheel is braked at low speed (split-mu). ASR can be switched off,
--     ESP cannot, like in a real bus.
--   * Retarder: while ABS, ESP, RSC or ASR intervene the retarder is released so the
--     drive axle cannot lock. Optionally the first part of the brake pedal only works
--     the retarder, the service brake joins further down the pedal.
--
-- Everything works from live geometry (wheel node positions), so the controller fits
-- every Wentward bus without per-model tuning. Control values are computed at graphics
-- rate; the wheel brake torques are applied every physics step.

local M = {}
M.type = "auxiliary"
-- run after retarderControl and the pack's retarder controller so our retarder values win
M.defaultOrder = 100000

local abs, min, max, sqrt, atan2, asin = math.abs, math.min, math.max, math.sqrt, math.atan2, math.asin
local G = 9.81

local function clamp01(x)
  return x < 0 and 0 or (x > 1 and 1 or x)
end

local function lerp(a, b, t)
  return a + (b - a) * t
end

-- Tuning. Values are for a 12 m low-floor city bus (~12-18 t).
local defaults = {
  minSpeed = 3.0,               -- m/s, below this ESP and RSC stay passive
  characteristicSpeed = 22,     -- m/s, understeer gradient of the single-track model
  frictionLimit = 0.85,         -- the reference yaw rate never asks for more than this * g
  oversteerDeadband = 0.1,      -- rad/s (3.4 deg/s)
  oversteerRelative = 0.5,      -- part of the reference yaw rate tolerated on top
  understeerDeadband = 0.12,    -- rad/s
  understeerRelative = 0.6,
  understeerMinSpeed = 12,      -- m/s, below ~30 km/h a bus pushing wide is no danger
  sideSlipThreshold = 0.16,     -- rad (6 deg) at the rear axle, normal driving stays below ~2 deg
  yawGain = 1.5,                -- brake factor per rad/s of yaw error
  sideSlipGain = 3.0,           -- brake factor per rad of sideslip past the threshold
  maxOversteerBrake = 0.5,      -- part of the wheel's brake torque
  maxUndersteerBrake = 0.2,
  understeerThrottleCut = 0.5,
  espDelay = 0.25,              -- s, a deviation must last this long before ESP acts
  measureFilter = 10,           -- 1/s, low pass on yaw rate and steer angle
  rscStart = 4.5,               -- m/s^2 lateral acceleration, RSC starts to act
  rscFull = 5.8,                -- m/s^2, full RSC intervention
  rscPrediction = 0.25,         -- s, look ahead on the lateral acceleration trend
  rscMaxBrake = 0.5,
  rscAllWheelBrake = 0.12,      -- extra brake on all wheels at full intervention to shed speed
  asrSlipThreshold = 0.2, 
  asrSlipAbsolute = 0.8,        -- m/s of slip always tolerated (tyre deformation, low speed)
  asrThrottleGain = 4.0,        -- throttle limit reduction per (slip - threshold) per second
  asrThrottleRecovery = 0.8,    -- per second
  asrBrakeMaxSpeed = 11,        -- m/s (40 km/h), ASR brakes single wheels only below this
  asrBrakeGain = 2.5,
  asrMaxBrake = 0.5,
  retarderPedal = true,
  retarderPedalZone = 0.3,      -- first 30 % of the pedal is retarder only
  retarderPedalZoneMax = 0.5,   -- retarder strength at the end of that zone (stage 3 of 6)
  retarderPedalFull = 0.75,     -- pedal position with the full retarder
  retarderFadeSpeedHigh = 5.0,  -- m/s, above this the retarder alone holds the first pedal zone
  retarderFadeSpeedLow = 1.5,   -- m/s, below this the service brake is back to normal
  lampBlinkHz = 2.5
}

local cfg = {}

-- wheel data
local wheelList = {}          -- {wd, id, axle = "front"|"rear", side = 1 left / -1 right}
local wheelExtra = {}         -- id -> extra brake torque [Nm] requested by ESP/RSC/ASR
local geometryReady = false
local wheelbase = 5.9
local rearAxleX = 0           -- rear axle group, relative to the reference node along the bus

-- vehicle state, updated at gfx rate
local lastDir = nil
local yawRate, yawRateRef, sideSlip, latAcc, latAccLast, latAccTrend = 0, 0, 0, 0, 0, 0
local speed, steerAngle = 0, 0
local driveSlip = 0

-- control state
local espActive, rscActive, asrActive, asrBrakeActive = false, false, false, false
local espTimer = 0
local asrEnabled = true
local espEnabled = true
local asrThrottleLimit = 1
local wroteThrottle = false
local serviceBrakeCoef = 1
local lampTimer = 0
local interventionCount = 0
local wasIntervening = false

-- retarder handling
local packRetarder = nil      -- controller "retarder" of the Wentward Pack (6 stages)
local packRetarderDevice = nil
local packStage, packManualStage = 0, 0
local packOrigUp, packOrigDown = nil, nil
local retarderControl = nil   -- BeamNG retarderControl (DriveTech bus setups)
local retarderDevice = nil    -- the hydrodynamicRetarder it controls
local retarderPedalValue = 0  -- 0..1 retarder request from the pedal
local retarderBlocked = false

local function resetState()
  lastDir = nil
  yawRate, yawRateRef, sideSlip, latAcc, latAccLast, latAccTrend = 0, 0, 0, 0, 0, 0
  speed, steerAngle, driveSlip = 0, 0, 0
  espActive, rscActive, asrActive, asrBrakeActive = false, false, false, false
  espTimer = 0
  asrThrottleLimit = 1
  serviceBrakeCoef = 1
  retarderPedalValue = 0
  retarderBlocked = false
  lampTimer = 0
  wasIntervening = false
  for id in pairs(wheelExtra) do
    wheelExtra[id] = 0
  end
  if wroteThrottle then
    electrics.values.throttleOverride = nil
    wroteThrottle = false
  end
end

-- Geometry ---------------------------------------------------------------------

local function frame()
  local dir = obj:getDirectionVector()
  local up = obj:getDirectionVectorUp()
  local left = up:cross(dir)
  return dir, up, left
end

local function wheelCenter(wd)
  return (obj:getNodePosition(wd.node1) + obj:getNodePosition(wd.node2)) * 0.5
end

local function buildGeometry()
  table.clear(wheelList)
  local dir, _, left = frame()
  local front = -math.huge
  local raw = {}
  for id, wd in pairs(wheels.wheels) do
    if wd.node1 and wd.node2 and (wd.brakeTorque or 0) > 0 then
      local c = wheelCenter(wd)
      local entry = {wd = wd, id = id, x = c:dot(dir), y = c:dot(left)}
      table.insert(raw, entry)
      front = max(front, entry.x)
    end
  end
  if #raw < 4 then
    return false
  end
  local rearSum, rearCount = 0, 0
  for _, e in ipairs(raw) do
    e.axle = (front - e.x) < 0.8 and "front" or "rear"
    e.side = e.y >= 0 and 1 or -1
    if e.axle == "rear" then
      rearSum = rearSum + e.x
      rearCount = rearCount + 1
    end
    wheelExtra[e.id] = 0
    table.insert(wheelList, e)
  end
  if rearCount == 0 then
    return false
  end
  -- with a tag axle the effective wheelbase lies between the rear axles
  rearAxleX = rearSum / rearCount
  wheelbase = max(front - rearAxleX, 2)
  geometryReady = true
  return true
end

-- signed steer angle of an axle, positive to the left
local function axleAngle(wd, dir, left)
  local a = obj:getNodePosition(wd.node2) - obj:getNodePosition(wd.node1)
  local ax, ay = a:dot(dir), a:dot(left)
  if ay < 0 then
    ax, ay = -ax, -ay
  end
  return atan2(-ax, ay)
end

local function measureSteerAngle(dir, left)
  local frontSum, frontCount, rearSum, rearCount = 0, 0, 0, 0
  for _, e in ipairs(wheelList) do
    if not e.wd.isBroken then
      local angle = axleAngle(e.wd, dir, left)
      if e.axle == "front" then
        frontSum, frontCount = frontSum + angle, frontCount + 1
      else
        rearSum, rearCount = rearSum + angle, rearCount + 1
      end
    end
  end
  if frontCount == 0 then
    return 0
  end
  local rear = rearCount > 0 and rearSum / rearCount or 0
  return frontSum / frontCount - rear
end

-- Retarder -----------------------------------------------------------------------

local function packRetarderUsable()
  if not packRetarderDevice then
    return false
  end
  local temp, maxTemp = packRetarderDevice.retarderTemp or 0, packRetarderDevice.maxTemp or math.huge
  return temp < maxTemp
end

local function setPackStage(target)
  target = max(0, min(6, target))
  local guard = 0
  while packStage < target and guard < 8 do
    packOrigUp()
    packStage = packStage + 1
    guard = guard + 1
  end
  while packStage > target and guard < 16 do
    packOrigDown()
    packStage = packStage - 1
    guard = guard + 1
  end
end

local function hookPackRetarder()
  packRetarder = controller.getController("retarder")
  packRetarderDevice = powertrain.getDevice("retarder")
  if not (packRetarder and packRetarder.retarderUp and packRetarder.retarderDown and packRetarderDevice and packRetarderDevice.setMode) then
    packRetarder, packRetarderDevice = nil, nil
    return
  end
  -- keep the pack's own functions on the controller: the controller table survives a
  -- reload of ours, and wrapping our own wrapper again would recurse forever
  packRetarder.dtbOrigUp = packRetarder.dtbOrigUp or packRetarder.retarderUp
  packRetarder.dtbOrigDown = packRetarder.dtbOrigDown or packRetarder.retarderDown
  packOrigUp, packOrigDown = packRetarder.dtbOrigUp, packRetarder.dtbOrigDown
  packStage, packManualStage = 0, 0
  -- the key bindings call these fields: track the stage the driver selects
  packRetarder.retarderUp = function()
    packManualStage = min(6, packManualStage + 1)
    if retarderPedalValue <= 0 and not retarderBlocked then
      setPackStage(packManualStage)
    end
  end
  packRetarder.retarderDown = function()
    packManualStage = max(0, packManualStage - 1)
    if retarderPedalValue <= 0 and not retarderBlocked then
      setPackStage(packManualStage)
    end
  end
end

local function updateRetarder(brakeInput, absActive, intervening)
  local hasRetarder = packRetarder ~= nil or retarderDevice ~= nil
  local usable = hasRetarder and (packRetarder == nil or packRetarderUsable())
  retarderBlocked = absActive or intervening

  -- pedal mapping
  serviceBrakeCoef = 1
  retarderPedalValue = 0
  if cfg.retarderPedal and usable and not retarderBlocked and brakeInput > 0.02 and speed > cfg.retarderFadeSpeedLow then
    local zone = cfg.retarderPedalZone
    -- gentle in the retarder zone, then up to full retarder further down the pedal
    if brakeInput <= zone then
      retarderPedalValue = cfg.retarderPedalZoneMax * clamp01(brakeInput / zone) ^ 1.5
    else
      local rest = clamp01((brakeInput - zone) / max(cfg.retarderPedalFull - zone, 0.01))
      retarderPedalValue = lerp(cfg.retarderPedalZoneMax, 1, rest)
    end
    local service = brakeInput > zone and (brakeInput - zone) / (1 - zone) or 0
    local blended = service / brakeInput
    -- the retarder loses its effect at low speed: hand the pedal back to the service brake
    local fade = clamp01((speed - cfg.retarderFadeSpeedLow) / (cfg.retarderFadeSpeedHigh - cfg.retarderFadeSpeedLow))
    serviceBrakeCoef = lerp(1, blended, fade)
  end

  if packRetarder then
    -- mirror the pack controller's own step down (it cannot be read back)
    local ws = electrics.values.wheelspeed or 0
    if ws < 0.5 or not packRetarderUsable() then
      packStage = max(packStage - 1, 0)
      packManualStage = min(packManualStage, packStage)
    end
    if retarderBlocked then
      setPackStage(0)
    elseif retarderPedalValue > 0 then
      setPackStage(max(packManualStage, math.ceil(retarderPedalValue * 6 - 0.01)))
    else
      setPackStage(packManualStage)
    end
  elseif retarderControl and retarderDevice then
    -- retarderControl has already set its coefficient this frame, we run after it
    if retarderBlocked then
      retarderDevice:setRetarderCoef(0)
    elseif retarderPedalValue > 0 then
      retarderDevice:setRetarderCoef(max(retarderDevice.desiredRetarderCoef or 0, retarderPedalValue))
    end
  end
end

-- Stock stability systems ----------------------------------------------------------

local function disableStockStability()
  local esc = controller.getController("esc")
  if esc and esc.setESCMode then
    pcall(esc.setESCMode, "ESC Off", true)
  end
  for _, name in ipairs({"yawControl", "tractionControl"}) do
    local c = controller.getController(name)
    if c and c.setParameters then
      pcall(c.setParameters, {isEnabled = false})
    end
  end
end

-- Control --------------------------------------------------------------------------

local function requestBrake(axle, side, factor)
  if factor <= 0 then
    return
  end
  for _, e in ipairs(wheelList) do
    if e.axle == axle and e.side == side then
      wheelExtra[e.id] = max(wheelExtra[e.id], e.wd.brakeTorque * min(factor, 1))
    end
  end
end

local function updateESP(dt, dir, up, left)
  local vel = obj:getVelocity()
  local vx, vy = vel:dot(dir), vel:dot(left)
  speed = vx

  -- yaw rate from the change of the heading, positive to the left
  if lastDir and dt > 0 then
    local s = lastDir:cross(dir):dot(up)
    local measured = asin(max(-1, min(1, s))) / dt
    yawRate = lerp(yawRate, measured, clamp01(dt * cfg.measureFilter))
  end
  lastDir = dir

  steerAngle = lerp(steerAngle, measureSteerAngle(dir, left), clamp01(dt * cfg.measureFilter))
  local v = max(abs(vx), 0.5)
  local ref = vx * steerAngle / (wheelbase * (1 + vx * vx / (cfg.characteristicSpeed * cfg.characteristicSpeed)))
  local limit = cfg.frictionLimit * G / v
  yawRateRef = max(-limit, min(limit, ref))
  -- sideslip at the rear axle: further forward a long bus shows slip angle in every corner
  local vyRear = vy + yawRate * rearAxleX
  sideSlip = vx > 1 and atan2(vyRear, vx) or 0

  local newLatAcc = vx * yawRate
  latAccTrend = lerp(latAccTrend, (newLatAcc - latAccLast) / max(dt, 1e-3), clamp01(dt * 8))
  latAccLast = newLatAcc
  latAcc = newLatAcc

  for id in pairs(wheelExtra) do
    wheelExtra[id] = 0
  end
  espActive, rscActive = false, false
  local throttleLimit = 1

  local reverse = (electrics.values.gearIndex or 0) < 0
  if vx < cfg.minSpeed or reverse or not espEnabled then
    espTimer = 0
    return throttleLimit
  end

  -- yaw control: work out what is needed, act only when it lasts
  local err = yawRate - yawRateRef
  local overYaw = abs(yawRate) > abs(yawRateRef) and (yawRate * yawRateRef >= 0 or abs(yawRateRef) < 0.02)
  local counterYaw = yawRate * yawRateRef < 0 and abs(yawRateRef) >= 0.02
  local slipExcess = max(abs(sideSlip) - cfg.sideSlipThreshold, 0)
  local wantAxle, wantSide, wantFactor, wantCut = nil, 0, 0, 0

  if overYaw or counterYaw or slipExcess > 0 then
    local band = cfg.oversteerDeadband + cfg.oversteerRelative * abs(yawRateRef)
    local yawPart = max(abs(err) - band, 0) * cfg.yawGain
    wantFactor = min(yawPart + slipExcess * cfg.sideSlipGain, cfg.maxOversteerBrake)
    -- moment against the yaw: braking the right wheels turns the bus right
    wantAxle, wantSide, wantCut = "front", (yawRate > 0 and -1 or 1), wantFactor
  elseif vx > cfg.understeerMinSpeed and abs(yawRateRef) > 0.02 and abs(steerAngle) > 0.015 then
    local deficit = abs(yawRateRef) - abs(yawRate)
    local band = cfg.understeerDeadband + cfg.understeerRelative * abs(yawRateRef)
    wantFactor = min(max(deficit - band, 0) * cfg.yawGain, cfg.maxUndersteerBrake)
    wantAxle, wantSide = "rear", (yawRateRef > 0 and 1 or -1)
    wantCut = cfg.understeerThrottleCut * wantFactor / cfg.maxUndersteerBrake
  end

  if wantFactor > 0.03 then
    espTimer = espTimer + dt
  else
    espTimer = max(espTimer - dt * 2, 0)
  end
  if wantFactor > 0.03 and espTimer >= cfg.espDelay then
    requestBrake(wantAxle, wantSide, wantFactor)
    espActive = true
    throttleLimit = min(throttleLimit, 1 - wantCut)
  end

  -- rollover protection
  local predicted = latAcc + latAccTrend * cfg.rscPrediction
  local lateral = max(abs(latAcc), abs(predicted) * (predicted * latAcc >= 0 and 1 or 0))
  if lateral > cfg.rscStart then
    local level = clamp01((lateral - cfg.rscStart) / (cfg.rscFull - cfg.rscStart))
    local outer = latAcc > 0 and -1 or 1
    requestBrake("front", outer, cfg.rscMaxBrake * level)
    if level >= 1 then
      for _, e in ipairs(wheelList) do
        wheelExtra[e.id] = max(wheelExtra[e.id], e.wd.brakeTorque * cfg.rscAllWheelBrake)
      end
    end
    throttleLimit = min(throttleLimit, 1 - 0.7 * level)
    rscActive = true
  end

  return throttleLimit
end

local function updateASR(dt, throttle)
  asrActive, asrBrakeActive = false, false
  driveSlip = 0
  if not asrEnabled then
    asrThrottleLimit = 1
    return 1
  end
  local reverse = (electrics.values.gearIndex or 0) < 0
  local groundSpeed = abs(speed)
  local slipLeft, slipRight, countLeft, countRight = 0, 0, 0, 0
  local worst = 0
  for _, e in ipairs(wheelList) do
    local wd = e.wd
    if wd.isPropulsed and not wd.isBroken then
      local wheelSpeed = abs(wd.angularVelocity * (wd.wheelDir or 1) * (wd.radius or 0.5))
      local excess = wheelSpeed - groundSpeed
      local slip = excess > cfg.asrSlipAbsolute and excess / max(groundSpeed, 2) or 0
      e.slip = slip
      worst = max(worst, slip)
      if e.side > 0 then
        slipLeft, countLeft = slipLeft + slip, countLeft + 1
      else
        slipRight, countRight = slipRight + slip, countRight + 1
      end
    else
      e.slip = 0
    end
  end
  driveSlip = worst

  if throttle > 0.05 and not reverse and worst > cfg.asrSlipThreshold then
    asrThrottleLimit = max(0.05, asrThrottleLimit - (worst - cfg.asrSlipThreshold) * cfg.asrThrottleGain * dt)
    asrActive = true
  else
    asrThrottleLimit = min(1, asrThrottleLimit + cfg.asrThrottleRecovery * dt)
    if asrThrottleLimit < 0.9 and throttle > 0.05 then
      asrActive = true
    end
  end

  -- split-mu: brake the wheel that spins more than the other side
  if throttle > 0.05 and groundSpeed < cfg.asrBrakeMaxSpeed then
    local avgLeft = countLeft > 0 and slipLeft / countLeft or 0
    local avgRight = countRight > 0 and slipRight / countRight or 0
    for _, e in ipairs(wheelList) do
      if e.slip and e.slip > 0 then
        local other = e.side > 0 and avgRight or avgLeft
        local factor = min((e.slip - other - 0.08) * cfg.asrBrakeGain, cfg.asrMaxBrake)
        if factor > 0.02 then
          wheelExtra[e.id] = max(wheelExtra[e.id], e.wd.brakeTorque * factor)
          asrBrakeActive = true
          asrActive = true
        end
      end
    end
  end
  return asrThrottleLimit
end

local function applyThrottleLimit(limit, throttle)
  if limit < 0.99 and throttle > limit then
    electrics.values.throttleOverride = limit
    wroteThrottle = true
  elseif wroteThrottle then
    electrics.values.throttleOverride = nil
    wroteThrottle = false
  end
end

local function updateLamps(dt, absActive)
  local intervening = espActive or rscActive or asrActive
  if intervening then
    lampTimer = lampTimer + dt
  else
    lampTimer = 0
  end
  local blink = intervening and ((lampTimer * cfg.lampBlinkHz) % 1 < 0.5) and 1 or 0
  local ev = electrics.values
  ev.esc = blink
  ev.tcs = (asrActive and blink == 1 or not asrEnabled) and 1 or 0
  ev.escActive = (espActive or rscActive) and 1 or 0
  ev.tcsActive = asrActive and 1 or 0
  ev.dtbEspLamp = blink
  ev.dtbEsp = espActive and 1 or 0
  ev.dtbRsc = rscActive and 1 or 0
  ev.dtbAsr = asrActive and 1 or 0
  ev.dtbAsrOff = asrEnabled and 0 or 1
  ev.dtbEspOff = espEnabled and 0 or 1
  ev.dtbAbs = absActive and 1 or 0
  ev.dtbYawRate = yawRate
  ev.dtbYawRateRef = yawRateRef
  ev.dtbSideSlip = sideSlip
  ev.dtbLatAcc = latAcc
  ev.dtbDriveSlip = driveSlip
  ev.dtbSteerAngle = steerAngle
  ev.dtbRetarderPedal = cfg.retarderPedal and 1 or 0
  ev.dtbRetarderRequest = retarderPedalValue
  ev.dtbRetarderStage = packRetarder and packStage or -1
  ev.dtbRetarderBlocked = retarderBlocked and 1 or 0
  ev.dtbServiceBrake = serviceBrakeCoef
  ev.dtbInterventions = interventionCount
  ev.dtbActive = 1
  if intervening and not wasIntervening then
    interventionCount = interventionCount + 1
  end
  wasIntervening = intervening
end

-- Hooks ------------------------------------------------------------------------------

local function updateGFX(dt)
  if not geometryReady and not buildGeometry() then
    return
  end
  local dir, up, left = frame()
  local throttle = clamp01(input.throttle or 0)
  local brake = clamp01(input.brake or 0)
  local absActive = (electrics.values.absActive or 0) == 1 or electrics.values.absActive == true

  local limit = updateESP(dt, dir, up, left)
  limit = min(limit, updateASR(dt, throttle))
  applyThrottleLimit(limit, throttle)

  local intervening = espActive or rscActive or asrBrakeActive
  updateRetarder(brake, absActive, intervening)
  updateLamps(dt, absActive)
end

local function updateWheelsIntermediate(dt)
  if not geometryReady then
    return
  end
  local coef = serviceBrakeCoef
  for _, e in ipairs(wheelList) do
    local wd = e.wd
    if not wd.isBroken then
      local desired = wd.desiredBrakingTorque
      if coef < 1 then
        local main = wd.desiredMainBrakingTorque or desired
        local parking = desired > main and desired or 0
        desired = max(main * coef, parking)
      end
      local extra = wheelExtra[e.id] or 0
      if extra > 0 then
        -- back off when the wheel starts to lock, ABS-like
        local ground = max(abs(speed), 0.1)
        local wheelSpeed = abs(wd.angularVelocity * (wd.radius or 0.5))
        extra = extra * clamp01((wheelSpeed / ground - 0.75) / 0.15)
        desired = desired + extra
      end
      wd.desiredBrakingTorque = min(desired, wd.brakeTorque)
    end
  end
end

-- Public API ---------------------------------------------------------------------------

local function setASR(enabled)
  asrEnabled = enabled and true or false
  if not asrEnabled then
    asrThrottleLimit = 1
  end
end

local function setESP(enabled)
  espEnabled = enabled and true or false
end

local function setRetarderPedal(enabled)
  cfg.retarderPedal = enabled and true or false
end

-- retarder stage from the UI: 0 = off, pack buses 1..6, retarderControl uses its own levels
local function changeRetarderStage(step)
  if packRetarder then
    packManualStage = max(0, min(6, packManualStage + step))
    if retarderPedalValue <= 0 and not retarderBlocked then
      setPackStage(packManualStage)
    end
  elseif retarderControl and retarderControl.changeRetarderSettingIndex then
    retarderControl.changeRetarderSettingIndex(step)
  end
end

local function retarderOff()
  if packRetarder then
    packManualStage = 0
    setPackStage(0)
  elseif retarderControl and retarderControl.setRetarderMode then
    retarderControl.setRetarderMode("off")
  end
end

local function setConfig(values)
  for k, v in pairs(values or {}) do
    if defaults[k] ~= nil and type(v) == type(defaults[k]) then
      cfg[k] = v
    end
  end
end

local function getState()
  return {
    asrEnabled = asrEnabled,
    espEnabled = espEnabled,
    retarderPedal = cfg.retarderPedal,
    hasRetarder = packRetarder ~= nil or retarderDevice ~= nil,
    esp = espActive,
    rsc = rscActive,
    asr = asrActive,
    wheelbase = wheelbase,
    wheels = #wheelList
  }
end

local function init(jbeamData)
  cfg = {}
  for k, v in pairs(defaults) do
    cfg[k] = v
  end
  setConfig(jbeamData)
  geometryReady = false
  table.clear(wheelList)
  table.clear(wheelExtra)
  resetState()
  asrEnabled = true
  interventionCount = 0
end

local function initLastStage()
  retarderControl = controller.getController("retarderControl")
  retarderDevice = nil
  if retarderControl and powertrain.getDevices then
    for _, device in pairs(powertrain.getDevices() or {}) do
      if device.type == "hydrodynamicRetarder" and device.setRetarderCoef then
        retarderDevice = device
        break
      end
    end
  end
  hookPackRetarder()
  disableStockStability()
end

local function reset()
  resetState()
  asrEnabled = true
  espEnabled = true
  -- the pack controller keeps its stage across a vehicle reset: bring it back to 0
  if packOrigDown then
    for _ = 1, 6 do
      packOrigDown()
    end
  end
  packStage, packManualStage = 0, 0
  geometryReady = false
  disableStockStability()
end

M.init = init
M.initLastStage = initLastStage
M.reset = reset
M.updateGFX = updateGFX
M.updateWheelsIntermediate = updateWheelsIntermediate

M.setASR = setASR
M.toggleASR = function()
  setASR(not asrEnabled)
  return asrEnabled
end
M.setRetarderPedal = setRetarderPedal
M.setESP = setESP
M.toggleESP = function()
  setESP(not espEnabled)
  return espEnabled
end
M.changeRetarderStage = changeRetarderStage
M.retarderOff = retarderOff
M.setConfig = setConfig
M.getState = getState
M.defaults = defaults

return M
