// DriveTech Bus ESP
// Warning lamps, live data and switches of the DriveTech bus ESP (all Wentward buses).
angular.module('beamng.apps')
.directive('driveTechBusEsp', [function () {
  return {
    template: `
      <div class="bngApp" style="width:100%; height:100%; background-color: rgba(0,0,0,0.7); color:#fff; padding:8px; box-sizing:border-box; font-family: inherit; display:flex; flex-direction:column; gap:7px; overflow:hidden; font-size:0.85em;">
        <div ng-if="!active" style="opacity:0.7;">Kein Wentward-Bus / DriveTech Bus ESP nicht aktiv</div>
        <div ng-if="active" style="display:flex; flex-direction:column; gap:7px; height:100%;">

          <div style="display:flex; gap:4px;">
            <div ng-repeat="l in lamps" style="flex:1; text-align:center; padding:5px 0; border-radius:4px; font-weight:bold; letter-spacing:0.5px; transition: background-color 0.05s;"
                 ng-style="{'background-color': l.on ? l.color : 'rgba(255,255,255,0.08)', color: l.on ? '#111' : 'rgba(255,255,255,0.45)'}">{{ l.label }}</div>
          </div>

          <div style="display:grid; grid-template-columns: 1fr auto; row-gap:2px; column-gap:8px;">
            <span style="opacity:0.7;">Gierrate ist / soll</span><span>{{ yaw }} / {{ yawRef }} &deg;/s</span>
            <span style="opacity:0.7;">Schwimmwinkel</span><span>{{ slipAngle }} &deg;</span>
            <span style="opacity:0.7;">Lenkwinkel R&auml;der</span><span>{{ steer }} &deg;</span>
            <span style="opacity:0.7;">Antriebsschlupf</span><span>{{ driveSlip }} %</span>
            <span style="opacity:0.7;">Eingriffe</span><span>{{ interventions }}</span>
          </div>

          <div>
            <div style="display:flex; justify-content:space-between; opacity:0.7;"><span>Querbeschleunigung</span><span>{{ latAcc }} m/s&sup2; ({{ latG }} g)</span></div>
            <div style="position:relative; height:7px; background:rgba(255,255,255,0.12); border-radius:3px; margin-top:2px;">
              <div style="position:absolute; left:0; top:0; bottom:0; border-radius:3px;" ng-style="{width: latBar + '%', 'background-color': latColor}"></div>
              <div style="position:absolute; top:-2px; bottom:-2px; width:2px; background:#ff9f0a;" ng-style="{left: rscMark + '%'}"></div>
            </div>
          </div>

          <div style="border-top:1px solid rgba(255,255,255,0.15); padding-top:6px; display:flex; flex-direction:column; gap:4px;">
            <div style="display:flex; justify-content:space-between; opacity:0.8;">
              <span>Retarder</span><span ng-if="retBlocked" style="color:#ff9f0a;">gesperrt (ABS/ESP)</span>
            </div>
            <div ng-if="hasRetarder" style="display:flex; align-items:center; gap:4px;">
              <div ng-click="lua('driveTechBus.retarderOff()')" style="cursor:pointer; padding:2px 7px; border-radius:3px; background-color:rgba(255,255,255,0.15);">Aus</div>
              <div ng-click="lua('driveTechBus.changeRetarderStage(-1)')" style="cursor:pointer; padding:2px 8px; border-radius:3px; background-color:rgba(255,255,255,0.15);">&minus;</div>
              <div style="flex:1; text-align:center; font-weight:bold;">{{ retText }}</div>
              <div ng-click="lua('driveTechBus.changeRetarderStage(1)')" style="cursor:pointer; padding:2px 8px; border-radius:3px; background-color:rgba(255,255,255,0.15);">+</div>
            </div>
            <div ng-if="!hasRetarder" style="opacity:0.6;">kein Retarder verbaut</div>
            <div style="height:5px; background:rgba(255,255,255,0.12); border-radius:2px;">
              <div style="height:100%; background:#d4892a; border-radius:2px;" ng-style="{width: retPedal + '%'}"></div>
            </div>
          </div>

          <div style="display:flex; gap:4px; margin-top:auto;">
            <div ng-click="lua('driveTechBus.toggleRetarderPedal()')" style="flex:1; cursor:pointer; text-align:center; padding:5px 0; border-radius:4px;"
                 ng-style="{'background-color': retPedalOn ? 'rgba(212,137,42,0.85)' : 'rgba(255,255,255,0.12)'}">Retarder am Pedal: {{ retPedalOn ? 'AN' : 'AUS' }}</div>
            <div ng-click="lua('driveTechBus.toggleESP()')" style="flex:1; cursor:pointer; text-align:center; padding:5px 0; border-radius:4px;"
                 ng-style="{'background-color': espOff ? 'rgba(255,159,10,0.85)' : 'rgba(255,255,255,0.12)'}">ESP: {{ espOff ? 'AUS' : 'AN' }}</div>
            <div ng-click="lua('driveTechBus.toggleASR()')" style="flex:1; cursor:pointer; text-align:center; padding:5px 0; border-radius:4px;"
                 ng-style="{'background-color': asrOff ? 'rgba(255,159,10,0.85)' : 'rgba(255,255,255,0.12)'}">ASR: {{ asrOff ? 'AUS' : 'AN' }}</div>
          </div>
        </div>
      </div>`,
    replace: true,
    restrict: 'EA',
    link: function (scope) {
      var streamsList = ['electrics']
      StreamsManager.add(streamsList)
      scope.$on('$destroy', function () {
        StreamsManager.remove(streamsList)
      })

      var DEG = 180 / Math.PI
      var RSC_START = 4.5
      var LAT_SCALE = 6 // m/s^2 at the end of the bar
      // retarderControl orders its settings as auto, off, then the manual levels
      var LEVELS = ['Auto', 'Aus', 'Stufe 1', 'Stufe 2', 'Stufe 3', 'Stufe 4', 'Stufe 5']

      scope.active = false
      scope.rscMark = RSC_START / LAT_SCALE * 100
      scope.lamps = [
        {key: 'esp', label: 'ESP', color: '#ffcc00', on: false},
        {key: 'asr', label: 'ASR', color: '#ffcc00', on: false},
        {key: 'rsc', label: 'RSC', color: '#ff9f0a', on: false},
        {key: 'abs', label: 'ABS', color: '#ffcc00', on: false},
        {key: 'ret', label: 'RET', color: '#5ac8fa', on: false}
      ]

      scope.lua = function (cmd) {
        bngApi.activeObjectLua('if driveTechBus then ' + cmd + ' end')
      }

      function fixed(x, d) {
        return (typeof x === 'number' ? x : 0).toFixed(d)
      }

      scope.$on('streamsUpdate', function (event, streams) {
        var e = streams.electrics
        if (!e) return
        scope.$evalAsync(function () {
          scope.active = e.dtbActive === 1
          if (!scope.active) return

          var blink = e.dtbEspLamp === 1
          scope.asrOff = e.dtbAsrOff === 1
          scope.espOff = e.dtbEspOff === 1
          scope.lamps[0].on = scope.espOff || (blink && (e.dtbEsp === 1 || e.dtbRsc === 1))
          scope.lamps[0].label = scope.espOff ? 'ESP AUS' : 'ESP'
          // ASR lamp: blinks while regulating, steady when switched off ("ASR OFF")
          scope.lamps[1].on = scope.asrOff || (blink && e.dtbAsr === 1)
          scope.lamps[1].label = scope.asrOff ? 'ASR AUS' : 'ASR'
          scope.lamps[2].on = e.dtbRsc === 1
          scope.lamps[3].on = e.dtbAbs === 1

          scope.yaw = fixed(e.dtbYawRate * DEG, 1)
          scope.yawRef = fixed(e.dtbYawRateRef * DEG, 1)
          scope.slipAngle = fixed(e.dtbSideSlip * DEG, 1)
          scope.steer = fixed(e.dtbSteerAngle * DEG, 1)
          scope.driveSlip = fixed(Math.min(e.dtbDriveSlip || 0, 9.99) * 100, 0)
          scope.interventions = e.dtbInterventions || 0

          var lat = Math.abs(e.dtbLatAcc || 0)
          scope.latAcc = fixed(lat, 1)
          scope.latG = fixed(lat / 9.81, 2)
          scope.latBar = Math.min(lat / LAT_SCALE, 1) * 100
          scope.latColor = lat > RSC_START ? '#ff453a' : (lat > RSC_START * 0.75 ? '#ff9f0a' : '#30d158')

          // retarder: Wentward Pack buses report 0..6, DriveTech setups use retarderControl
          var stage = e.dtbRetarderStage
          if (typeof stage === 'number' && stage >= 0) {
            scope.hasRetarder = true
            scope.retText = stage === 0 ? 'Aus' : 'Stufe ' + stage + ' / 6'
            scope.lamps[4].on = stage > 0
          } else if (typeof e.retarder_levelIndex === 'number') {
            scope.hasRetarder = true
            scope.retText = LEVELS[e.retarder_levelIndex - 1] || ''
            scope.lamps[4].on = (e.retarder_actual || 0) > 0.02
          } else {
            scope.hasRetarder = false
            scope.lamps[4].on = false
          }
          scope.retBlocked = e.dtbRetarderBlocked === 1
          scope.retPedalOn = e.dtbRetarderPedal === 1
          scope.retPedal = Math.round(Math.min(Math.max(e.dtbRetarderRequest || 0, 0), 1) * 100)
        })
      })
    }
  }
}])
