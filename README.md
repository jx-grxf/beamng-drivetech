<div align="center">

# DriveTech

**BMW-style driving electronics for BeamNG.drive**

Driving experience control · DSC / DTC / DSC OFF · xDrive · realistic automatic shift logic · launch control · auto start-stop · auto hold · ECO PRO coasting · 0-100 timer

![BeamNG.drive](https://img.shields.io/badge/BeamNG.drive-0.39-orange)
![Lua](https://img.shields.io/badge/Lua-LuaJIT%202.1-blue)
![CI](https://github.com/jx-grxf/beamng-drivetech/actions/workflows/ci.yml/badge.svg)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

</div>

---

DriveTech loads into **every** vehicle automatically. Each feature checks whether the car has the hardware it needs and simply stays off otherwise. For the **ETK 800** it also ships the complete BMW 3 Series Touring (F31 LCI) range, from 316d to 340i, with xDrive, manual, M Sport and ALPINA versions and realistic engine, gearbox and chassis data.

## Contents

- [Features](#features)
- [Installation](#installation)
- [Usage](#usage)
- [Which cars?](#which-cars)
- [ETK 800 as a BMW 3 Series](#etk-800-as-a-bmw-3-series)
- [DriveTech Bus](#drivetech-bus)
- [Settings](#settings)
- [What DriveTech never does](#what-drivetech-never-does)
- [Development](#development)

## Features

Everything DriveTech has at a glance:

| Feature | What it does | Where |
|---|---|---|
| **Driving experience control** | ECO PRO, COMFORT, SPORT, SPORT+. Also switches the vehicle's own drive modes (dampers, steering, ...). | radial menu, key binding |
| **Throttle map per profile** | ECO PRO soft and progressive, SPORT+ sharp. Pedal to the floor (kickdown) is always 100 %. | automatic |
| **Automatic shift logic** | Upshifts promptly after lifting off in D instead of hanging in gear at high rpm. SPORT holds the gear, downshifts when braking hard and never upshifts mid-corner. | automatic |
| **DSC / DTC / DSC OFF** | DSC = the car's stock tuning. DTC allows a lot more slip and still catches you. DSC OFF disables traction and stability control (ABS stays on). | radial menu, key binding |
| **xDrive** | Rear-biased preload of the AWD clutch per DSC mode, fully locked when pulling away below 20 km/h. | automatic |
| **Launch control** | Automatic/DCT: brake + full throttle, release the brake. Manual: clutch + full throttle, drop the clutch. On torque converter automatics the converter is unloaded so the engine can actually reach launch rpm. Like BMW, only in SPORT+ or with DTC / DSC OFF (configurable). | radial menu, key binding |
| **Auto start-stop** | Engine switches off at a standstill on the brake in D and restarts when you release the brake. ECO PRO and COMFORT only. | radial menu, key binding |
| **Auto hold** | Holds the car after stopping, throttle releases it. Off by default. | radial menu, key binding |
| **ECO PRO coasting** | Between 50 and 160 km/h the engine is decoupled when you lift off and idles while the car rolls. | automatic in ECO PRO |
| **0-100 timer** | 0-100, 0-200, 100-200 km/h and the 1/4 mile. Starts automatically when you pull away. | UI app *DriveTech 0-100 Timer* |
| **Rain** | Rain with wet roads on any map, light / medium / heavy. Paved surfaces get about 25 % less grip (stock wet asphalt only loses about 6 %). | UI app *DriveTech Rain*, key binding |
| **Aquaplaning** | Optional, only while it rains. Water builds up on the road over time; each tyre floats on its own depending on speed, water depth, tread depth (8 / 5 / 3 / 1.6 mm), tyre pressure and width. Puddles and ruts hold more water, so one side can float before the other. New tyres in 8 mm water float at about 85-90 km/h, tyres at 1.6 mm already at about 60-65 km/h. | UI app *DriveTech Rain*, key binding |
| **ETK 800 BMW setups** | The whole F31 LCI Touring range: 318i, 320i, 330i, 340i, 316d, 318d, 320d, 320d EfficientDynamics, 325d, 330d, 335d (plus the what-if 340d), xDrive and 6-speed manual versions, 4 M Sport and 4 ALPINA B3 S / D3 setups (31 configurations) with BMW engine, gearbox and final drive data. | vehicle selector → ETK 800 |
| **ETK 800 BMW parts** | 13 ECUs (BMW and ALPINA), ZF 8HP50 gearbox, BMW 6-speed manual, adjustable final drive, adaptive chassis with sliders for springs, ride height, dampers and anti-roll bars. | parts menu, category *DriveTech* |
| **F31 instrument cluster** (beta) | BMW F31-style cluster in orange or white, drawn live: needles, warning lamps, DriveTech profile, DSC mode, auto-stop and launch control. Needs the *ETK 800 Improved Interior* mod by Milendur. | parts menu, slot *gauges* |
| **DriveTech Bus** (separate mod) | Iveco Urbanway and Crossway LE drivetrains for the Wentward DT35L, DT40L and DT45L, with retarder, kickdown and firmer dampers. | `DriveTech_Bus.zip`, see [DriveTech Bus](#drivetech-bus) |
| **Bus ESP** (in DriveTech Bus) | Stability control for every Wentward bus: yaw control, rollover protection, ASR, retarder on the brake pedal and retarder release during ABS / ESP. ESP and ASR can be switched off. | automatic, UI app *DriveTech Bus ESP*, key bindings |

## Installation

1. Download `DriveTech.zip` from [Releases](../../releases).
2. Put the zip **as is** (do not extract) into your mods folder:
   `Documents\BeamNG.drive\current\mods` (or `<your BeamNG user folder>\current\mods`).
3. Start BeamNG (or enable it in the mod manager) and spawn a vehicle.

For the bus setups put `DriveTech_Bus.zip` into the same folder (see [DriveTech Bus](#drivetech-bus)).

On the first vehicle DriveTech creates `settings/driveTech.json` with all default values.

## Usage

**Radial menu:** Vehicle features → **DriveTech**. Profile, DSC mode and every feature on/off.

**Key bindings:** Options → Controls → category *Vehicle* → bind the `DriveTech:` actions:

| Action | Suggestion |
|---|---|
| DriveTech: Cycle drive profile | button next to the shifter / wheel button |
| DriveTech: DSC / DTC / DSC OFF | free wheel button |
| DriveTech: Toggle launch control | optional |
| DriveTech: Toggle auto start-stop | optional |
| DriveTech: Toggle auto hold | optional |
| DriveTech: Reload settings | after editing the JSON |
| DriveTech: Toggle rain | category *Gameplay*, optional |
| DriveTech: Toggle aquaplaning | category *Gameplay*, optional |

**Adding the 0-100 app (0.39):** `Esc` → **UI Apps** (UI edit mode) → **Add App** in the middle of the screen → pick *DriveTech 0-100 Timer* → place it. To move it later, click the app once to select it, then drag. The *DriveTech Rain* app is added the same way.

## Which cars?

DriveTech works with any car but only uses what the car has:

| Hardware in the car | Features |
|---|---|
| Torque converter automatic | shift logic, throttle map, launch control (with converter unloading), start-stop, auto hold, coasting |
| Dual clutch (DCT) | shift logic, throttle map, launch control, start-stop, auto hold |
| Manual | throttle map, launch control (clutch), auto hold |
| Modern driving electronics (DSE / drivingDynamics) | DSC / DTC / DSC OFF, drive mode linking |
| Electronically clutched AWD | xDrive |

**Recommended stock vehicles**

| Vehicle | Support |
|---|---|
| **ETK 800-Series** | ★★★ everything, plus the BMW setups and chassis parts |
| **ETK K-Series** | ★★★ everything (except the 800 chassis parts) |
| **Cherrier FCV Vivace** | ★★★ DSC/DTC, DCT, AWD |
| **Civetta Scintilla** | ★★★ DSC/DTC, DCT, AWD |
| **Hirochi SBR4** | ★★★ DSC/DTC, DCT, AWD |
| **Bruckell Bastion** | ★★☆ DSC/DTC, torque converter, AWD |
| **Hirochi Sunburst** | ★★☆ DSC/DTC, torque converter / DCT |
| Gavril Grand Marshal, Bruckell LeGran, Soliad Lansdale, ETK I-Series, Ibishu Pessima/Covet, ... | ★☆☆ automatic features (shift logic, throttle map, launch, start-stop, coasting) |

Modded vehicles work the same way as long as they use the same BeamNG components.

## ETK 800 as a BMW 3 Series

The ETK 800 is BeamNG's take on the BMW 3 Series (F30/F31). Its stock 8-speed automatic has the exact ratios of the ZF 8HP70 used in the 330d and 335d. DriveTech adds the complete F31 LCI Touring range (vehicle selector → ETK 800): 31 configurations with BMW's engine, gearbox and final drive data, plus ALPINA and M Sport versions.

**Petrol**

| Configuration | Engine | Power / torque | Gearbox | Final drive | 0-100 km/h (BMW) |
|---|---|---|---|---|---|
| DriveTech 318i Touring | B38 | 136 PS / 220 Nm | 8-speed Steptronic | 3.231 | 9.3 s |
| DriveTech 318i Touring (manual) | B38 | 136 PS / 220 Nm | 6-speed manual | 3.077 | 9.2 s |
| DriveTech 320i Touring | B48 | 184 PS / 290 Nm ¹ | ZF 8HP50 | 2.813 | 7.5 s |
| DriveTech 320i Touring (manual) | B48 | 184 PS / 290 Nm | 6-speed manual | 3.385 | 7.5 s |
| DriveTech 320i xDrive Touring | B48 | 184 PS / 290 Nm ¹ | ZF 8HP50 | 2.813 | 7.9 s |
| DriveTech 330i Touring | B48 | 252 PS / 350 Nm | ZF 8HP50 | 2.813 | 5.9 s |
| DriveTech 330i xDrive Touring | B48 | 252 PS / 350 Nm | ZF 8HP50 | 2.813 | 6.0 s |
| DriveTech 340i Touring | B58 | 326 PS / 450 Nm | ZF 8HP50 | 2.813 | 5.1 s |
| DriveTech 340i xDrive Touring | B58 | 326 PS / 450 Nm | ZF 8HP50 | 2.813 | 5.0 s |

**Diesel**

| Configuration | Engine | Power / torque | Gearbox | Final drive | 0-100 km/h (BMW) |
|---|---|---|---|---|---|
| DriveTech 316d Touring | B47 | 116 PS / 270 Nm | ZF 8HP50 | 2.813 | 11.3 s |
| DriveTech 316d Touring (manual) | B47 | 116 PS / 270 Nm | 6-speed manual | 3.077 | 11.4 s |
| DriveTech 318d Touring | B47 | 150 PS / 320 Nm | ZF 8HP50 | 2.813 | 8.9 s |
| DriveTech 318d Touring (manual) | B47 | 150 PS / 320 Nm | 6-speed manual | 3.231 | 9.0 s |
| DriveTech 320d Touring | B47 | 190 PS / 400 Nm | ZF 8HP50 | 2.813 | 7.5 s |
| DriveTech 320d Touring (manual) | B47 | 190 PS / 400 Nm | 6-speed manual | 3.154 | 7.7 s |
| DriveTech 320d xDrive Touring | B47 | 190 PS / 400 Nm | ZF 8HP50 | 2.813 | 7.7 s |
| DriveTech 320d EfficientDynamics Edition Touring | B47 | 163 PS / 400 Nm | ZF 8HP50 | 2.813 | 8.2 s |
| DriveTech 325d Touring | B47 twin turbo | 224 PS / 450 Nm | ZF 8HP50 | 2.813 ² | approx. 6.3 s ² |
| DriveTech 330d Touring | N57 | 258 PS / 560 Nm | ZF 8HP70 | 2.563 | 5.6 s |
| DriveTech 330d xDrive Touring | N57 | 258 PS / 560 Nm | ZF 8HP70 | 2.563 | 5.4 s |
| DriveTech 335d xDrive Touring | N57 twin turbo | 313 PS / 630 Nm | ZF 8HP70 | 2.563 | 4.9 s |
| DriveTech 340d Touring / 340d xDrive Touring | N57 twin turbo | 313 PS / 630 Nm | ZF 8HP70 | 2.563 | – (what-if, see below) |

**M Sport and ALPINA**

| Configuration | Based on | What changes |
|---|---|---|
| DriveTech 320i / 320d / 330i / 330d M Sport Touring | the matching RWD model | M Sport suspension (10 mm lower, about 15 % firmer springs and dampers, thicker anti-roll bars), M Sport brakes, M aero bumpers, 19" wheels |
| DriveTech ALPINA B3 S Biturbo Touring (+ Allrad) | 340i | 440 PS / 660 Nm (2500-4500 rpm), 8-speed Switch-Tronic, no speed limiter. 0-100 km/h 4.3 s (Allrad 4.0 s), 303 km/h ² |
| DriveTech ALPINA D3 Biturbo Touring (+ Allrad) | 340d | 350 PS / 700 Nm (1750-2750 rpm), 8-speed Switch-Tronic, no speed limiter. 0-100 km/h 4.8 s (Allrad 4.6 s), about 275 km/h ² |

¹ BMW gives the 320i 290 Nm with the manual and 270 Nm with Steptronic. Both share one ECU with 290 Nm.
² Not in BMW's 09/2018 data sheet (the 325d had already been dropped, ALPINA publishes its own data). Power and torque from auto-data.net, mobile.de and AUTO BILD. Final drives are assumptions: the BMW value of the same engine family.

- **ZF 8HP50** (316d, 318d, 320d, 325d, 320i, 330i, 340i): 5.000 / 3.200 / 2.143 / 1.720 / 1.314 / 1.000 / 0.822 / 0.640, reverse 3.456
- **ZF 8HP70** (330d, 335d, 340d, ALPINA) and the 318i Steptronic: 4.714 / 3.143 / 2.106 / 1.667 / 1.285 / 1.000 / 0.839 / 0.667 (stock ETK gearbox)
- **6-speed manuals:** 318i 4.552 / 2.548 / 1.659 / 1.230 / 1.000 / 0.830 (R 4.138), 320i 4.002 / 2.130 / 1.395 / 1.000 / 0.780 / 0.668 (R 3.647), 316d and 318d the same with a 2.108 second gear, 320d 4.110 / 2.248 / 1.403 / 1.000 / 0.802 / 0.659 (R 3.727).
- **318i:** the B38 is a 1.5 l three-cylinder. The ETK has no three-cylinder, so the 318i runs the ETK 2.0 four-cylinder turned down to the B38's 136 PS / 220 Nm.
- **340d:** the F31 never had a 340d. The diesel top model was the 335d xDrive (N57 twin turbo, 313 PS at 4400 rpm, 630 Nm from 1500 to 2500 rpm), and the 340d uses exactly its data. A rear-wheel drive version did not exist in the F31 LCI either, so the 340d Touring is a what-if car. The real car is the 335d xDrive Touring.
- **340i:** B58 with 326 PS from 5500 to 6500 rpm and 450 Nm from 1380 to 5000 rpm. It runs on staggered 19" wheels (245/35 front, 265/35 rear).
- Speed limiters follow BMW's top speeds: 250 km/h for the 330i, 340i, 325d, 330d, 335d and 340d, 230 km/h for the 320i and 320d, 210 km/h for the 318i, 316d and 318d. The ALPINAs have none.

**Calibration:** `tools/gen_etk.py` writes the new ECUs and configurations. It reproduces BeamNG's own torque curve (base torque, exhaust, turbo model and friction) and computes the turbo efficiency per rpm so that the in-game curve follows BMW's torque plateau and power band. Against the hand-tuned ECUs it agrees with the game within about 1 %. The generated ECUs land within 1 % of BMW's figures (318i: 138 PS / 220 Nm). The 340i ECU gives approx. 328 PS / 452 Nm (flat from 2000 to 5000 rpm), the 340d approx. 315 PS / 636 Nm. 320d and 330d come from BeamNG's own measurements of the stock calibrations the DriveTech ECUs are based on (approx. 192 hp / 405 Nm and 265 hp / 570 Nm).

Sources: BMW Group media information *Technische Daten BMW 3er Touring, gültig ab 09/2018* (every BMW model: power, torque, gear ratios, final drives, 0-100 km/h, top speed), BMW Group technical data *BMW 3 Series Touring LCI (F31)* (edition 11/2018), BMW press kit *330d xDrive Touring* (03/2013), ADAC car catalogue *340i Touring xDrive Steptronic* (07/15-06/18), auto-data.net (325d, 340i xDrive), mobile.de and AUTO BILD (ALPINA B3 S / D3).

**New parts in the parts / tuning menu** (category *DriveTech*):

| Part | Slot | Sliders |
|---|---|---|
| DriveTech 318i / 320i / 330i ECU | i4 petrol ECU | boost, rev limiter |
| DriveTech 340i ECU, DriveTech ALPINA B3 S Biturbo ECU | i6 petrol ECU | boost, rev limiter |
| DriveTech 316d / 318d / 320d / 320d EfficientDynamics / 325d ECU | i4 diesel ECU | boost, rev limiter |
| DriveTech 330d / 340d ECU, DriveTech ALPINA D3 Biturbo ECU | i6 diesel ECU | boost, rev limiter |
| DriveTech 8-Speed Automatic (ZF 8HP50) | transmission | – (petrol and diesel version) |
| DriveTech 6-Speed Manual (BMW) | transmission | every gear ratio (petrol and diesel version) |
| DriveTech front / rear final drive | final drive | ratio 2.2 to 4.1 |
| DriveTech Adaptive Front Struts | front struts | spring rate, ride height, bump / rebound |
| DriveTech Rear Springs / Adaptive Rear Shocks | rear springs, rear shocks | spring rate, ride height, bump / rebound |
| DriveTech Sway Bars | front / rear sway bar | stiffness (with mm reference) |

The chassis defaults match the ETK ttSport+ adaptive suspension, which is already close to the wheel rates of an F3x with Adaptive M suspension (approx. 26 N/mm front). The drive modes still switch the dampers between soft, regular and hard. The ride height sliders hold the height when the spring rate changes, so the M Sport setup really sits 10 mm lower.

## DriveTech Bus

A separate mod, `DriveTech_Bus.zip`, with Iveco drivetrains for the Wentward buses. It does not need DriveTech and DriveTech does not need it. The stock DT40L works on its own; the DT35L, DT45L and the CNG setups need the [Wentward Pack](https://www.beamng.com/resources/wentward-pack.4628/) by DaddelZeit and AiTorror. The bus mod only adds parts, configurations and the [bus ESP](#bus-esp) and copies nothing from the pack.

| Vehicle | Configuration | Engine | Final drive |
|---|---|---|---|
| Wentward DT40L | DriveTech Urbanway 12 m 360 | Cursor 9 diesel, 360 PS / 1650 Nm | 4.63 |
| Wentward DT40L | DriveTech Urbanway 12 m 360 (full load) | as above, every seat taken plus 60 standing passengers | 4.63 |
| Wentward DT40L | DriveTech Crossway LE 12 m 400 | Cursor 9 diesel, 400 PS / 1700 Nm | 4.63 |
| Wentward DT40L | DriveTech Crossway LE Line 12 m 400 (intercity) | Cursor 9 diesel, 400 PS / 1700 Nm, firmer dampers | 4.10 |
| Wentward DT40L | DriveTech Urbanway 12 m CNG 310 (Wentward Pack) | Cursor 9 NG, 310 PS / 1300 Nm | 4.63 |
| Wentward DT35L | DriveTech Urbanway 10.5 m 360 | Cursor 9 diesel, 360 PS / 1650 Nm | 4.63 |
| Wentward DT35L | DriveTech Urbanway 10.5 m CNG 310 | Cursor 9 NG, 310 PS / 1300 Nm | 4.63 |
| Wentward DT45L | DriveTech Crossway LE 14.5 m 400 | Cursor 9 diesel, 400 PS / 1700 Nm | 4.63 |

All of them use a ZF EcoLife 6-speed automatic (3.364 / 1.909 / 1.421 / 1.000 / 0.720 / 0.615, reverse stays at 5.03), a speed limiter at 100 km/h and power steering.

**Driving**

- **Shifting:** at part throttle the gearbox upshifts at about 1500 rpm like a real city bus. Floor it and it holds the gear up to 2150 rpm (kickdown, slider *Kickdown shift speed*). The converter locks from 2nd gear above 1000 rpm, and the engine torque is cut during upshifts. The stock bus locked up at 600 rpm with full torque through every shift, which made the body pitch on its air springs.
- **Retarder:** an output retarder with up to 3000 Nm at the gearbox output and a 400 kW limit. It starts in *Auto* and then brakes along with the brake pedal. *Alt+Y* / *Alt+H* step through Off and levels 1 to 5. The actions *Increase / Decrease retarder level* can be bound to wheel buttons under Options → Controls. Throttle, gear changes and ABS switch it off for the moment.
- **Dampers:** 40 % firmer than stock at the front, 30 % at the rear (slider per axle, 1.0 = stock).
- **Stop brake and kneeling** come from the stock bus: an open door holds the bus below 7 km/h, *G* kneels, *O* opens the doors.
- **Load:** seated passengers are the visible seat occupants (89 kg each). The slider *Standing passengers* (0 to 70, 75 kg each) adds the rest as ballast on the low floor.
- **UI app *DriveTech Bus*:** retarder level and braking, doors, stop brake, kneeling.

### Bus ESP

The Wentward buses have no stability control or only an old one, so DriveTech Bus brings its own. It loads into **every** Wentward bus by itself (model `citybus*`: the stock DT40L and all buses of the Wentward Pack, with or without the DriveTech setups) and replaces the bus's own ESC or yaw control while it runs. ABS stays stock.

It is tuned to leave you alone in normal fast driving and to step in only when the bus really slides or is about to tip, so you can carry speed into corners and still be caught.

| Function | What it does |
|---|---|
| **Yaw control** | Compares the measured yaw rate with the one the steering asks for (single-track model from the real front wheel angle, measured on the wheel nodes) and the sideslip at the rear axle. Oversteer: brakes the outer front wheel. Understeer above about 45 km/h: brakes the inner rear wheel and takes some throttle. A deviation has to last a quarter of a second before it acts. |
| **Rollover protection (RSC)** | From 4.5 m/s² lateral acceleration (with a short look ahead on the trend) it brakes the outer front wheel and reduces the throttle, at 5.8 m/s² also all wheels lightly. It never cuts the engine completely. |
| **ASR** | Drive wheel slip against the true ground speed. Reduces the throttle; below 40 km/h a single spinning wheel is braked (split-mu). |
| **Retarder on the brake pedal** | The first 30 % of the pedal is retarder only and gentle (up to stage 3 of 6), further down the service brake joins in and the retarder reaches full strength at 75 %. Full pedal is always full braking. Below about 15 km/h the pedal goes back to the service brake. Can be switched off, the choice is saved. |
| **Retarder release** | While ABS, ESP, RSC or the ASR brake intervene the retarder is released so the drive axle cannot lock, then it returns to the selected stage. |

- **UI app *DriveTech Bus ESP*:** ESP, ASR, RSC, ABS and RET lamps (ESP and ASR blink while they act and stay lit when switched off), yaw rate actual / target, sideslip, wheel angle, drive slip, lateral acceleration with the RSC mark, intervention count, retarder Off / − / + with its stage, and the switches *Retarder on pedal*, *ESP* and *ASR*. The analog Wentward cockpit has no switchable warning lamps, so the lamps live in the app; buses with a digital dash get the stock `esc` / `tcs` signals.
- **Key bindings** (Options → Controls, search for *DriveTech Bus*): *ESP off / on*, *ASR off / on*, *Retarder on the brake pedal*, *Retarder stage up / down*. The Wentward Pack has its own *Retarder Up / Down* actions without a default key; both work.
- ESP and ASR come back on when the bus is reset.

**Calibration:** `tools/gen_bus.py` writes all parts for the stock DT40L (`citybus_*` slots) and for the Wentward Pack buses (`citybus_ai_*` slots) from one source. It computes the turbo efficiency curve from BeamNG's turbo model so that net torque at full boost follows the Iveco figures. Engine block, sound and empty weight stay stock (DT40L: about 12.3 t, the Crossway LE 12 m is listed at 12.2 t).

- The 4.63 final drive is from a test of the Crossway LE 360. No figure was found for the Urbanway, so it uses the same ratio.
- The Urbanway 10.5 m uses the 12 m drivetrain.
- The CNG engine runs on the Cursor 9 NG figures from the Urbanway brochure. The brochure gives no speed band, so rated speed is set to 2000 rpm.

Sources: FPT Industrial data sheet *Cursor 9* (power, torque), busplaner bus test *Iveco Urbanway* (torque range), busnetz bus test 05/2019 *Iveco Crossway LE* (gearbox, final drive), Iveco Bus *Urbanway* brochure 2022 (CNG).

**Parts** (category *DriveTech*): Cursor 9 turbo 360 / 400 and Cursor 9 NG turbo 310 (boost), Cursor 9 engine management (rev and speed limiter), ZF EcoLife gearbox with retarder (kickdown speed), EcoLife torque converter, rear final drive (3.0 to 6.5), front / rear / tag axle shocks (damping), standing passengers (count).

## Settings

Everything can be changed in `<BeamNG user folder>/current/settings/driveTech.json`. After saving, press *DriveTech: Reload settings* in game.

Values for a single vehicle model go under `vehicles.<model>`:

```json
{
  "launch": { "rpm": "auto", "requireSportPlusOrDtc": true },
  "vehicles": {
    "etk800": {
      "launch": { "rpm": 2800 },
      "autoHold": { "enabled": true },
      "profiles": { "default": "sport" }
    }
  }
}
```

<details>
<summary><b>All options</b></summary>

| Section | Option | Default | Meaning |
|---|---|---|---|
| | `enabled` | `true` | DriveTech on/off |
| | `showMessages` | `true` | messages in the top left |
| `profiles` | `default` | `comfort` | profile when you get in |
| | `linkVehicleDriveModes` | `true` | switch the vehicle's drive modes too |
| | `vehicleDriveModeMap` | see file | which vehicle mode belongs to which profile |
| `stability` | `default` | `dsc` | `dsc`, `dtc` or `off` |
| | `dtc.tcSlipThreshold` | `0.3` | allowed wheel slip in DTC |
| | `dtc.yawSlipAngleThreshold` | `0.2` | allowed slip angle in DTC |
| `xdrive` | `dsc/dtc/off.minimumLock` | `0.4/0.3/0.2` | AWD clutch preload (0-1) |
| | `launchLockBelowKmh` | `20` | full lock when pulling away up to this speed |
| `shiftLogic` | `profiles.<p>.holdTime` | `0.2-6 s` | how long the gear is held after lifting off |
| | `profiles.<p>.decay` | `2.5-0.15` | how quickly it upshifts afterwards |
| | `profiles.<p>.floor` | `0-0.55` | minimum sportiness (higher = later shift points) |
| | `cornerHoldLateralAccel` | `3.5` | no upshifts above this lateral acceleration (m/s²) |
| `pedalMap` | `profiles.<p>.exponent` | `1.6-0.75` | curve (>1 soft, <1 sharp) |
| | `profiles.<p>.riseRate` | `1.5-20` | how fast the throttle opens |
| `launch` | `rpm` | `auto` | `auto` or a fixed rpm |
| | `requireSportPlusOrDtc` | `true` | BMW rule: only in SPORT+ or DTC / DSC OFF |
| | `converterHoldCoef` | `0.2` | converter unloading while armed (lower = revs more freely) |
| `startStop` | `profiles` | ECO PRO, COMFORT | profiles where it is active |
| | `stopDelay` | `1.0` | seconds at a standstill before the engine stops |
| `autoHold` | `enabled` | `false` | auto hold |
| | `holdBrake` | `0.6` | brake pressure while holding |
| `coasting` | `minKmh` / `maxKmh` | `50` / `160` | speed range for coasting |

</details>

## What DriveTech never does

- **Nothing on AI and traffic cars.** Features only run while a player sits in the car. Getting out resets everything.
- **Nothing on cars without the hardware.** A car without a torque converter gets no converter features, a car without driving electronics keeps its stock ESC. The only exception is the bus ESP of DriveTech Bus, which replaces the stock ESC of the Wentward buses.
- **No overwritten stock files.** DriveTech only adds its own files and parts.
- **No crash because of one feature.** Every feature runs isolated. On an error it is logged, switched off and its changes are undone, everything else keeps running.
- **Cruise control and friends win.** The throttle map steps aside as soon as something else controls the throttle.

## Development

```
mod/                       contents of DriveTech.zip
  lua/vehicle/extensions/auto/driveTech.lua   entry point, loaded for every vehicle
  lua/vehicle/driveTech/config.lua            defaults, JSON load/save
  lua/vehicle/driveTech/features/*.lua        one file per feature
  lua/ge/extensions/core/input/actions/       key bindings
  lua/ge/extensions/driveTechRain.lua         rain, wet grip, water film, loaded by scripts/driveTech/modScript.lua
  lua/vehicle/extensions/auto/driveTechAquaplaning.lua   aquaplaning per tyre
  lua/vehicle/driveTech/aquaplaning.lua       aquaplaning model (critical speed, puddles)
  ui/modules/apps/DriveTechLaunchTimer/       0-100 app
  ui/modules/apps/DriveTechRain/              rain + aquaplaning app
  vehicles/                                   ETK parts and configurations
  vehicles/common/etk/driveTech_etk_f31_ecus.jbeam   generated by tools/gen_etk.py, do not edit (also most etk800/drivetech_*.pc)
mod_bus/                   contents of DriveTech_Bus.zip
  vehicles/citybus*/                          bus configurations and key bindings
  vehicles/*/driveTechBus*_parts.jbeam        generated by tools/gen_bus.py, do not edit
  lua/vehicle/controller/driveTechBus/retarderDefault.lua   arms the retarder in Auto on spawn
  lua/vehicle/controller/driveTechBus/esp.lua bus ESP: yaw control, RSC, ASR, retarder blending
  lua/vehicle/extensions/auto/driveTechBusESP.lua   loads the ESP into every citybus* model, API for the app
  lua/ge/extensions/core/input/actions/       bus key bindings
  ui/modules/apps/DriveTechBus/               bus driver display
  ui/modules/apps/DriveTechBusESP/            ESP lamps, live data and switches
tests/                     scenario tests with BeamNG mocks (LuaJIT 2.1)
tools/build.py             validates every jbeam/json file and builds both zips
tools/gen_bus.py           bus parts and turbo calibration for the stock and Wentward Pack buses
tools/gen_etk.py           F31 ECUs (turbo calibration) and ETK 800 configurations
```

```bash
pip install lupa
python tests/run_tests.py          # 60 scenarios: launch, shift logic, start-stop, DSC, xDrive, AI safety, bus ESP, ...
python tools/gen_bus.py            # after changing bus parts, prints the resulting torque curves
python tools/gen_etk.py --report   # after changing F31 ECUs or configs, prints BMW vs in-game power / torque
python tools/build.py              # validate + build the zips
python tools/build.py --install    # also copy it into the BeamNG mods folder
```

---

DriveTech is a fan project and is not affiliated with BMW AG, Iveco or BeamNG GmbH. License: [MIT](LICENSE)
