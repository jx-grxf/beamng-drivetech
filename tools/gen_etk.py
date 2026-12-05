"""Generates the DriveTech F31 LCI ECUs and vehicle configurations for the ETK 800.

    python tools/gen_etk.py            # write the files
    python tools/gen_etk.py --report   # also print the dyno table of every ECU

Every ECU is calibrated against BMW's published torque and power curve. The dyno below
reproduces BeamNG's own torque curve (turbocharger.getTorqueCoefs and the torque table of
combustionEngine): base torque plus the stock exhaust modifier, times the turbo coefficient,
minus engine friction. It matches the game's numbers of the hand-tuned DriveTech ECUs
within about 1 %.

Engine and turbo data below are copied from the stock ETK parts (vehicles/common/etk,
BeamNG.drive 0.39) so that this script runs without the game files.

Sources: BMW Group media information "Technische Daten BMW 3er Touring, gültig ab 09/2018"
(all BMW models, gear ratios, final drives, 0-100 km/h, top speed); 325d (discontinued before
09/2018) and ALPINA B3 S / D3: auto-data.net, mobile.de and AUTO BILD.
Output is plain JSON, which jbeam accepts.
"""
import json
import math
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOD = os.path.join(ROOT, "mod")
VEH = os.path.join(MOD, "vehicles", "etk800")
ECU_FILE = "vehicles/common/etk/driveTech_etk_f31_ecus.jbeam"
AUTHORS = "jx-grxf"

PSI = 6894.757293178
# BeamNG turbocharger.lua: torque coef = 1 + 0.0000087 * boost[Pa] * efficiency(rpm)
TURBO_COEF = 0.0000087

# Stock exhaust of every ETK engine (torqueModExhaust, added to the base torque)
EXHAUST_MOD = [[0, 0], [1000, -4], [2000, -7.5], [3000, -12], [4000, -16], [5000, -20], [6000, -22],
               [7000, -23.5], [8000, -30]]

BASE = {
    "i4p": {"slot": "etk_engine_i4_2.0_ecu", "maxRPM": 7000, "friction": 14, "dynamicFriction": 0.0239,
            "torque": [[0, 0], [500, 135], [1000, 177], [2000, 214], [2500, 230], [3000, 233], [4000, 238],
                       [4500, 235], [5000, 228], [6000, 212], [7000, 163], [7500, 150]],
            "pressurePSI": [[0, -3.5], [30000, -1.5], [60000, 15], [90000, 19], [150000, 22], [200000, 27],
                            [250000, 33]],
            "backPressureCoef": 5e-07, "frictionCoef": 15.5},
    "i4d": {"slot": "etk_engine_i4_2.0_diesel_ecu", "maxRPM": 5500, "friction": 16, "dynamicFriction": 0.0239,
            "torque": [[0, 0], [350, 105], [600, 152], [1000, 158], [1750, 172], [2000, 179.5], [2500, 188.5],
                       [3000, 186], [4000, 173], [4500, 168], [5000, 160], [6000, 142]],
            "pressurePSI": [[0, -3.5], [24000, -1.5], [60000, 22], [90000, 30], [150000, 34], [200000, 39],
                            [250000, 45]],
            "backPressureCoef": 5e-07, "frictionCoef": 15.5},
    "i6p": {"slot": "etk_engine_i6_3.0_petrol_ecu", "maxRPM": 7000, "friction": 15, "dynamicFriction": 0.0239,
            "torque": [[0, 0], [350, 170], [700, 235], [1000, 273], [2000, 330], [2500, 352], [3000, 358],
                       [4000, 360], [5000, 354], [6000, 353], [6500, 350], [7000, 310], [7500, 270], [8000, 225],
                       [9000, 130]],
            "pressurePSI": [[0, -3.5], [30000, -1], [60000, 3], [90000, 5], [150000, 7], [200000, 12],
                            [250000, 17]],
            "backPressureCoef": 7e-06, "frictionCoef": 20.0},
    "i6d": {"slot": "etk_engine_i6_3.0_diesel_ecu", "maxRPM": 5500, "friction": 18, "dynamicFriction": 0.0239,
            "torque": [[0, 0], [350, 160], [700, 202], [1000, 233], [2000, 337.5], [3000, 352], [4000, 326],
                       [5000, 252], [6000, 130], [8000, 10]],
            "pressurePSI": [[0, -3.5], [24000, -1.5], [60000, 19], [90000, 23], [150000, 28], [200000, 35],
                            [250000, 40]],
            "backPressureCoef": 5e-06, "frictionCoef": 25.5},
}

# Calibration targets. torque from..to (Nm plateau), power kw from..to, then the ECU's hardware:
# boost = wastegate start (psi), exhaust = maxExhaustPower (both from the closest stock ETK ECU).
ENGINES = {
    "318i": {"kind": "i4p", "label": "318i (B38, 136 PS / 220 Nm)", "value": 900,
             "torque": 220, "t": (1250, 4300), "kw": 100, "p": (4400, 6000), "rev": 6500,
             "boost": 5, "exhaust": 700, "limit": 210},
    "320i": {"kind": "i4p", "label": "320i (B48, 184 PS / 290 Nm)", "value": 1200,
             "torque": 290, "t": (1350, 4250), "kw": 135, "p": (5000, 6500), "rev": 7000,
             "boost": 10, "exhaust": 800, "limit": 230},
    "330i": {"kind": "i4p", "label": "330i (B48, 252 PS / 350 Nm)", "value": 1700,
             "torque": 350, "t": (1450, 4800), "kw": 185, "p": (5200, 6500), "rev": 7000,
             "boost": 20, "exhaust": 1000, "limit": 250},
    "316d": {"kind": "i4d", "label": "316d (B47, 116 PS / 270 Nm)", "value": 900,
             "torque": 270, "t": (1250, 2750), "kw": 85, "p": (4000, 4000), "rev": 4800,
             "boost": 14, "exhaust": 2000, "limit": 210},
    "318d": {"kind": "i4d", "label": "318d (B47, 150 PS / 320 Nm)", "value": 1100,
             "torque": 320, "t": (1500, 3000), "kw": 110, "p": (4000, 4000), "rev": 5000,
             "boost": 18, "exhaust": 2000, "limit": 210},
    "320d_ed": {"kind": "i4d", "label": "320d EfficientDynamics (B47, 163 PS / 400 Nm)", "value": 1300,
                "torque": 400, "t": (1750, 2250), "kw": 120, "p": (4000, 4000), "rev": 5000,
                "boost": 26.5, "exhaust": 1500, "limit": 230},
    "325d": {"kind": "i4d", "label": "325d (B47 twin turbo, 224 PS / 450 Nm)", "value": 1800,
             "torque": 450, "t": (1500, 3000), "kw": 165, "p": (4400, 4400), "rev": 5200,
             "boost": 32, "exhaust": 2000, "limit": 250},
    "alpina_b3s": {"kind": "i6p", "label": "ALPINA B3 S Biturbo (440 PS / 660 Nm)", "value": 4500,
                   "torque": 660, "t": (2500, 4500), "kw": 324, "p": (5500, 6250), "rev": 7000,
                   "boost": 16, "exhaust": 15000, "limit": "off"},
    "alpina_d3": {"kind": "i6d", "label": "ALPINA D3 Biturbo (350 PS / 700 Nm)", "value": 3500,
                  "torque": 700, "t": (1750, 2750), "kw": 257, "p": (4000, 4500), "rev": 5200,
                  "boost": 24, "exhaust": 5000, "limit": "off"},
}


def curve(points):
    pts = sorted((float(x), float(y)) for x, y in points)

    def f(x):
        if x <= pts[0][0]:
            return pts[0][1]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            if x <= x1:
                return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
        return pts[-1][1]
    return f


EXHAUST = curve(EXHAUST_MOD)


def idle(e):
    return 800 if e["kind"].endswith("d") else 650


def target_torque(e, rpm):
    """BMW's full-load curve: spool-up, torque plateau, transition, power plateau, fall-off."""
    t0, t1 = e["t"]
    p0, p1 = e["p"]
    peak_power = e["kw"] * 1000
    av = lambda r: r * math.pi / 30  # noqa: E731
    if rpm < t0:
        # turbo spool-up: about half the plateau just above idle
        lo = idle(e)
        frac = 0.5 + 0.5 * max(0.0, min(1.0, (rpm - lo) / (t0 - lo)))
        return e["torque"] * frac
    if rpm <= t1:
        return min(e["torque"], peak_power / av(rpm))
    if rpm < p0:
        a = min(e["torque"], peak_power / av(t1))
        b = peak_power / av(p0)
        return a + (b - a) * (rpm - t1) / (p0 - t1)
    if rpm <= p1:
        return peak_power / av(rpm)
    # past the power band power drops off towards the rev limiter
    drop = max(0.55, 1 - 0.35 * (rpm - p1) / max(e["rev"] - p1, 500))
    return peak_power / av(rpm) * drop


def exhaust_factor(e, rpm):
    lo = idle(e)
    if rpm <= 0:
        return 0.1 if e["kind"].endswith("d") else 0.0
    if rpm < e["t"][0]:
        return round(0.4 + 0.6 * max(0.0, (rpm - lo)) / (e["t"][0] - lo), 2)
    return 1.0


def boost_at(e, rpm, ef):
    """Steady boost (psi) the way getTorqueCoefs estimates it, wastegate included."""
    b = BASE[e["kind"]]
    max_av = b["maxRPM"] * math.pi / 30
    av = rpm * math.pi / 30
    press = curve(b["pressurePSI"])
    max_turbo_av = max(p[0] for p in b["pressurePSI"]) * math.pi / 30
    turbo_av = math.sqrt(max(0.9 * av / max_av * ef * e["exhaust"] - b["frictionCoef"], 0) / b["backPressureCoef"])
    turbo_av = min(turbo_av, max_turbo_av)
    # wastegate range defaults to 0.01 psi, the estimate uses half of it
    return min(press(turbo_av * 30 / math.pi), e["boost"] + 0.005)


def grid(e):
    rows = [0, idle(e), 1000]
    rpm = 1250
    while rpm <= e["rev"] + 1000:
        rows.append(rpm)
        rpm += 250 if rpm < 3000 else 500
    for r in (e["t"][0], e["t"][1], e["p"][0], e["p"][1]):
        if r not in rows:
            rows.append(r)
    return sorted(rows)


def calibrate(e):
    b = BASE[e["kind"]]
    base = curve(b["torque"])
    rows = []
    for rpm in grid(e):
        ef = exhaust_factor(e, rpm)
        if rpm == 0:
            rows.append([0, 0.0, ef])
            continue
        p = boost_at(e, rpm, ef)
        gross = target_torque(e, rpm) + b["friction"] + b["dynamicFriction"] * rpm * math.pi / 30
        raw = base(rpm) + EXHAUST(rpm)
        if p < 1.0:
            # turbo not spooled yet: keep a stock-like efficiency, the curve is set by the next rows
            eff = 0.5
        else:
            eff = (gross / raw - 1) / (TURBO_COEF * p * PSI)
        eff = min(max(eff, 0.0), 3.0)
        if rpm > e["rev"]:
            # beyond the rev limiter only the fall-off matters: never rise again
            eff = min(eff, rows[-1][1])
        rows.append([rpm, round(eff, 3), ef])
    return rows


def dyno(e, rows, boost=None):
    """Net torque (Nm) and power (kW) per rpm, as the game's torque curve shows it."""
    b = BASE[e["kind"]]
    base = curve(b["torque"])
    eff = curve([[r[0], r[1]] for r in rows])
    ef = curve([[r[0], r[2]] for r in rows])
    out = []
    saved = e["boost"]
    if boost is not None:
        e["boost"] = boost
    for rpm in range(500, b["maxRPM"], 50):
        if rpm > e["rev"]:
            break
        av = rpm * math.pi / 30
        p = boost_at(e, rpm, ef(rpm))
        tq = (base(rpm) + EXHAUST(rpm)) * (1 + TURBO_COEF * p * PSI * eff(rpm)) - b["friction"] - b["dynamicFriction"] * av
        out.append((rpm, tq, tq * av / 1000))
    e["boost"] = saved
    return out


def peaks(e, rows):
    d = dyno(e, rows)
    t = max(d, key=lambda r: r[1])
    p = max(d, key=lambda r: r[2])
    return t[1], t[0], p[2], p[0]


def ecu_part(key, e):
    rows = calibrate(e)
    b = BASE[e["kind"]]
    tq, _, kw, _ = peaks(e, rows)
    var = key.replace("alpina_", "")
    boost_var, rev_var = f"$dt_{var}_boost", f"$dt_{var}_revlimit"
    name = e["label"]
    limit = e["limit"]
    return {
        "information": {"authors": AUTHORS, "name": f"DriveTech {name}", "value": e["value"]},
        "slotType": b["slot"],
        "slots": [["type", "default", "description"],
                  ["etk_engine_ecu_speedlimit", f"etk_engine_ecu_speedlimit_{limit}", "Speed Limiter", {"coreSlot": True}]],
        "variables": [
            ["name", "type", "unit", "category", "default", "min", "max", "title", "description"],
            [boost_var, "range", "psi", "DriveTech", e["boost"], max(1, round(e["boost"] * 0.6)), round(e["boost"] * 1.5),
             "Boost (wastegate)", f"Stock approx. {e['boost']} psi. Higher = more power", {"stepDis": 0.5}],
            [rev_var, "range", "rpm", "DriveTech", e["rev"], e["rev"] - 600, e["rev"] + 500,
             "Rev limiter", f"Stock approx. {e['rev']} rpm", {"stepDis": 50}],
        ],
        "mainEngine": {"revLimiterRPM": rev_var, "revLimiterType": "soft"},
        "turbocharger": {
            "wastegateStart": boost_var,
            "maxExhaustPower": e["exhaust"],
            # engineRPM, efficiency, exhaustFactor. Generated by tools/gen_etk.py,
            # in game approx. {tq:.0f} Nm / {kw * 1.35962:.0f} PS
            "engineDef": rows,
        },
    }


# ---------------------------------------------------------------- vehicle configurations

ENGINE_PARTS = {
    "i4p": {"etk_engine": "etk_engine_i4_2.0", "etk_engine_i4_2.0_internals": "etk_engine_i4_2.0_internals",
            "etk_exhaust_i4_2.0_petrol": "etk_exhaust_i4_2.0_petrol",
            "etk_intake_i4_2.0_petrol": "etk_intake_i4_2.0_petrol_turbo", "etk_oilpan_i4": "etk_oilpan_i4",
            "etk800_fueltank": "etk800_fueltank", "skin_gauges": "etk800_gauges_metric"},
    "i4d": {"etk_engine": "etk_engine_i4_2.0_diesel",
            "etk_engine_i4_2.0_diesel_internals": "etk_engine_i4_2.0_diesel_internals",
            "etk_exhaust_i4_2.0_diesel": "etk_exhaust_i4_2.0_diesel",
            "etk_intake_i4_2.0_diesel": "etk_intake_i4_2.0_diesel_turbo", "etk_oilpan_i4": "etk_oilpan_i4",
            "etk800_fueltank": "etk800_fueltank_diesel", "skin_gauges": "etk800_gauges_metric_diesel"},
}
ENGINE_KEYS = ("etk_engine_i4_2.0", "etk_exhaust_i4_2.0", "etk_intake_i4_2.0", "etk_engine_i6", "etk_exhaust_i6",
               "etk_intake_i6")

GEARBOX = {
    # automatic: part, final drive. The plain ETK 8-speed has the 8HP70 / 8HP45 ratios 4.714 ... 0.667
    "8hp50": "etk_transmission_8A_drivetech_8hp50",
    "8hp50_diesel": "etk_transmission_8A_diesel_drivetech_8hp50",
    "8a": "etk_transmission_8A",
    "8a_diesel": "etk_transmission_8A_diesel",
    "6mt": "etk_transmission_6M_drivetech",
    "6mt_diesel": "etk_transmission_6M_diesel_drivetech",
}

# BMW 6-speed manuals (R, 1-6), BMW technical data 09/2018
MANUAL = {
    "318i": [4.138, 4.552, 2.548, 1.659, 1.230, 1.000, 0.830],
    "320i": [3.647, 4.002, 2.130, 1.395, 1.000, 0.780, 0.668],
    "x18d": [3.647, 4.002, 2.108, 1.395, 1.000, 0.780, 0.668],  # 316d, 318d
    "320d": [3.727, 4.110, 2.248, 1.403, 1.000, 0.802, 0.659],
}

# M Sport suspension: 10 mm lower, firmer springs, dampers and anti-roll bars than the DriveTech base setup
M_SPORT_VARS = {"$dt_rideheight_F": -0.01, "$dt_rideheight_R": -0.01, "$dt_spring_F": 34500, "$dt_spring_R": 39000,
                "$dt_bump_F": 8000, "$dt_rebound_F": 10500, "$dt_bump_R": 7000, "$dt_rebound_R": 9800,
                "$dt_arb_F": 5420, "$dt_arb_R": 1300}
M_SPORT_PARTS = {"etk800_brake_F": "etk800_brake_F_tt", "etk800_brake_R": "etk800_brake_R_tt",
                 "etk800_bumper_F": "etk800_bumper_F_tt", "etk800_bumper_R": "etk800_bumper_R_tt",
                 "etk800_diffuser_R_tt": "etk800_diffuser_R_tt",
                 "tire_F_19x9": "tire_F_245_35_19_sport", "tire_R_19x9": "tire_R_245_35_19_sport",
                 "wheel_F_5": "etk_wheel_09b_19x9_F", "wheel_R_5": "etk_wheel_09b_19x9_R"}
M_SPORT_DROP = ("etk800_diffuser_R", "etk800_cladding_bumper_R", "tire_F_18x9", "tire_R_18x9")

# key: file suffix. tpl: existing config to start from. ecu: ENGINES key or an existing ECU part name.
CONFIGS = [
    # --- petrol
    {"key": "318i", "tpl": "320d", "ecu": "318i", "box": "8a", "fd": 3.231, "letter": "150",
     "bmw": "136 PS / 220 Nm, 8-speed Steptronic", "acc": 9.3, "vmax": 210, "price": 36500},
    {"key": "318i_manual", "tpl": "320d", "ecu": "318i", "box": "6mt", "gears": "318i", "fd": 3.077, "letter": "150",
     "bmw": "136 PS / 220 Nm, 6-speed manual", "acc": 9.2, "vmax": 210, "price": 34500},
    {"key": "320i", "tpl": "320d", "ecu": "320i", "box": "8hp50", "fd": 2.813, "letter": "190",
     "bmw": "184 PS / 290 Nm (BMW Steptronic: 270 Nm), ZF 8HP50", "acc": 7.5, "vmax": 228, "price": 40000},
    {"key": "320i_manual", "tpl": "320d", "ecu": "320i", "box": "6mt", "gears": "320i", "fd": 3.385, "letter": "190",
     "bmw": "184 PS / 290 Nm, 6-speed manual", "acc": 7.5, "vmax": 230, "price": 38000},
    {"key": "320i_xdrive", "tpl": "320d_xdrive", "ecu": "320i", "box": "8hp50", "fd": 2.813, "letter": "x250",
     "bmw": "184 PS / 290 Nm (BMW Steptronic: 270 Nm), ZF 8HP50", "acc": 7.9, "vmax": 223, "price": 42500},
    {"key": "330i", "tpl": "320d", "ecu": "330i", "box": "8hp50", "fd": 2.813, "letter": "250",
     "bmw": "252 PS / 350 Nm, ZF 8HP50", "acc": 5.9, "vmax": 250, "price": 47000},
    {"key": "330i_xdrive", "tpl": "320d_xdrive", "ecu": "330i", "box": "8hp50", "fd": 2.813, "letter": "x250",
     "bmw": "252 PS / 350 Nm, ZF 8HP50", "acc": 6.0, "vmax": 250, "price": 49500},
    # --- diesel
    {"key": "316d", "tpl": "320d", "ecu": "316d", "box": "8hp50_diesel", "fd": 2.813, "letter": "150d",
     "bmw": "116 PS / 270 Nm, ZF 8HP50", "acc": 11.3, "vmax": 198, "price": 37500},
    {"key": "316d_manual", "tpl": "320d", "ecu": "316d", "box": "6mt_diesel", "gears": "x18d", "fd": 3.077,
     "letter": "150d", "bmw": "116 PS / 270 Nm, 6-speed manual", "acc": 11.4, "vmax": 200, "price": 35500},
    {"key": "318d", "tpl": "320d", "ecu": "318d", "box": "8hp50_diesel", "fd": 2.813, "letter": "150d",
     "bmw": "150 PS / 320 Nm, ZF 8HP50", "acc": 8.9, "vmax": 210, "price": 40000},
    {"key": "318d_manual", "tpl": "320d", "ecu": "318d", "box": "6mt_diesel", "gears": "x18d", "fd": 3.231,
     "letter": "150d", "bmw": "150 PS / 320 Nm, 6-speed manual", "acc": 9.0, "vmax": 210, "price": 38000},
    {"key": "320d_manual", "tpl": "320d", "ecu": None, "box": "6mt_diesel", "gears": "320d", "fd": 3.154,
     "letter": "190d", "bmw": "190 PS / 400 Nm, 6-speed manual", "acc": 7.7, "vmax": 230, "price": 40000},
    {"key": "320d_ed", "tpl": "320d", "ecu": "320d_ed", "box": "8hp50_diesel", "fd": 2.813, "letter": "190d",
     "name": "320d EfficientDynamics Edition", "bmw": "163 PS / 400 Nm, ZF 8HP50", "acc": 8.2, "vmax": 222,
     "price": 41000},
    {"key": "325d", "tpl": "320d", "ecu": "325d", "box": "8hp50_diesel", "fd": 2.813, "letter": "190d",
     "bmw": "224 PS / 450 Nm, ZF 8HP50", "acc": 6.3, "vmax": 240, "price": 46000, "approx": True},
    {"key": "335d_xdrive", "tpl": "340d_xdrive", "ecu": None, "box": None, "fd": 2.563, "letter": None,
     "bmw": "313 PS / 630 Nm, ZF 8HP70", "acc": 4.9, "vmax": 250, "price": 55500},
    # --- M Sport (BMW option: 10 mm lower, firmer, M Sport brakes, M aero, 19" wheels)
    {"key": "320i_msport", "tpl": "320d", "ecu": "320i", "box": "8hp50", "fd": 2.813, "letter": "190",
     "name": "320i M Sport", "msport": True, "bmw": "184 PS / 290 Nm (BMW Steptronic: 270 Nm), ZF 8HP50", "acc": 7.5, "vmax": 228,
     "price": 45000},
    {"key": "320d_msport", "tpl": "320d", "ecu": None, "box": None, "fd": 2.813, "letter": "190d",
     "name": "320d M Sport", "msport": True, "bmw": "190 PS / 400 Nm, ZF 8HP50", "acc": 7.5, "vmax": 226,
     "price": 46500},
    {"key": "330i_msport", "tpl": "320d", "ecu": "330i", "box": "8hp50", "fd": 2.813, "letter": "250",
     "name": "330i M Sport", "msport": True, "bmw": "252 PS / 350 Nm, ZF 8HP50", "acc": 5.9, "vmax": 250,
     "price": 52000},
    {"key": "330d_msport", "tpl": "330d", "ecu": None, "box": None, "fd": 2.563, "letter": None,
     "name": "330d M Sport", "msport": True, "bmw": "258 PS / 560 Nm, ZF 8HP70", "acc": 5.6, "vmax": 250,
     "price": 54500},
    # --- ALPINA (8-speed Switch-Tronic, final drives not published: BMW values of the same engine family)
    {"key": "alpina_b3s", "tpl": "340i", "ecu": "alpina_b3s", "box": "8a", "fd": 2.813, "letter": None,
     "name": "ALPINA B3 S Biturbo", "bmw": "440 PS / 660 Nm, 8-speed Switch-Tronic", "acc": 4.3, "vmax": 303,
     "price": 72000, "approx": True},
    {"key": "alpina_b3s_allrad", "tpl": "340i_xdrive", "ecu": "alpina_b3s", "box": "8a", "fd": 2.813,
     "letter": None, "name": "ALPINA B3 S Biturbo Allrad", "bmw": "440 PS / 660 Nm, 8-speed Switch-Tronic",
     "acc": 4.0, "vmax": 300, "price": 75000, "approx": True},
    {"key": "alpina_d3", "tpl": "340d", "ecu": "alpina_d3", "box": "8a_diesel", "fd": 2.563, "letter": None,
     "name": "ALPINA D3 Biturbo", "bmw": "350 PS / 700 Nm, 8-speed Switch-Tronic", "acc": 4.8, "vmax": 276,
     "price": 66000, "approx": True},
    {"key": "alpina_d3_allrad", "tpl": "340d_xdrive", "ecu": "alpina_d3", "box": "8a_diesel", "fd": 2.563,
     "letter": None, "name": "ALPINA D3 Biturbo Allrad", "bmw": "350 PS / 700 Nm, 8-speed Switch-Tronic",
     "acc": 4.6, "vmax": 270, "price": 69000, "approx": True},
]


def ecu_part_name(key):
    return f"{BASE[ENGINES[key]['kind']]['slot']}_drivetech_{key}"


def load_pc(name):
    return json.load(open(os.path.join(VEH, f"drivetech_{name}.pc"), encoding="utf-8"))


def kind_of(parts):
    eng = parts["etk_engine"]
    return {"etk_engine_i4_2.0": "i4p", "etk_engine_i4_2.0_diesel": "i4d",
            "etk_engine_i6_3.0": "i6p", "etk_engine_i6_3.0_diesel": "i6d"}[eng]


def build_config(c):
    pc = load_pc(c["tpl"])
    parts = dict(pc["parts"])
    vars_ = dict(pc.get("vars", {}))
    xdrive = parts.get("etk_transfer_case") == "etk_transfer_case_AWD"
    if c["ecu"]:
        e = ENGINES[c["ecu"]]
        if kind_of(parts) != e["kind"]:
            # swap the whole engine (only i4 diesel -> i4 petrol happens here)
            for k in [k for k in parts if k.startswith(ENGINE_KEYS) or k in ("etk800_fueltank", "skin_gauges")]:
                del parts[k]
            parts.update(ENGINE_PARTS[e["kind"]])
        for k in [k for k in parts if k.endswith("_ecu")]:
            del parts[k]
        parts[BASE[e["kind"]]["slot"]] = ecu_part_name(c["ecu"])
        parts["etk_engine_ecu_speedlimit"] = f"etk_engine_ecu_speedlimit_{e['limit']}"
    kind = kind_of(parts)
    if c.get("box"):
        parts["etk_transmission"] = GEARBOX[c["box"]]
        if c["box"].startswith("6mt"):
            parts.pop("etk_converter", None)
            parts["etk_flywheel"] = "etk_flywheel_heavy" if kind.endswith("d") else "etk_flywheel"
            parts["etk800_shifter"] = "etk800_shifter_M"
            parts["etk800_steer"] = "etk800_steer"
            r = MANUAL[c["gears"]]
            vars_.update({"$dt_6mt_R": r[0], **{f"$dt_6mt_{i}": r[i] for i in range(1, 7)}})
        else:
            parts["etk_converter"] = "etk_converter_diesel" if kind.endswith("d") else "etk_converter"
    if c.get("letter"):
        slot = "etk800_lettering_4" if kind.startswith("i4") else "etk800_lettering_6"
        for k in ("etk800_lettering_4", "etk800_lettering_6"):
            parts.pop(k, None)
        parts[slot] = f"etk800_lettering_{c['letter']}"
    if c.get("msport"):
        for k in M_SPORT_DROP:
            parts.pop(k, None)
        for k in [k for k in parts if k.startswith(("tire_", "wheel_"))]:
            del parts[k]
        parts.update(M_SPORT_PARTS)
        vars_.update(M_SPORT_VARS)
        vars_.update({"$camber_FR": 1.006, "$camber_RR": 0.99, "$toe_FR": 0.9996, "$toe_RR": 0.9982})
    vars_["$dt_finaldrive"] = c["fd"]
    pc["parts"] = dict(sorted(parts.items()))
    pc["vars"] = dict(sorted(vars_.items()))
    return pc, xdrive, kind


def model_name(c):
    if c.get("name"):
        return c["name"]
    return c["key"].replace("_xdrive", " xDrive").replace("_manual", "")


def info(c, xdrive, kind):
    name = model_name(c)
    manual = (c.get("box") or "").startswith("6mt")
    title = f"DriveTech {name} Touring" + (" (manual)" if manual else "")
    data_note = "approximate data" if c.get("approx") else "BMW data"
    desc = (f"BMW-style {name} Touring ({c['bmw']}, {c['fd']:.3f} final drive, {data_note}: "
            f"0-100 km/h {c['acc']} s, {c['vmax']} km/h) with the DriveTech chassis.")
    if c.get("msport"):
        desc = desc.replace("DriveTech chassis", "M Sport chassis (10 mm lower, firmer, M Sport brakes)")
    return {
        "Body Style": "Wagon", "Config Type": "Custom",
        "Fuel Type": "Diesel" if kind.endswith("d") else "Gasoline",
        "Induction Type": "Turbo", "Propulsion": "ICE",
        "Transmission": "Manual" if manual else "Automatic",
        "Population": 0, "Value": c["price"], "Configuration": title, "Description": desc,
        "Drivetrain": "AWD" if xdrive else "RWD",
    }


def outputs():
    """Every generated file: relative path -> text."""
    files = {}
    ecus = {ecu_part_name(k): ecu_part(k, e) for k, e in ENGINES.items()}
    files[ECU_FILE] = json.dumps(ecus, indent=1) + "\n"
    for c in CONFIGS:
        pc, xdrive, kind = build_config(c)
        files[f"vehicles/etk800/drivetech_{c['key']}.pc"] = json.dumps(pc, indent=2) + "\n"
        files[f"vehicles/etk800/info_drivetech_{c['key']}.json"] = json.dumps(info(c, xdrive, kind), indent=2) + "\n"
    return files


def report():
    print(f"{'ECU':<12} {'BMW':>16} {'in game':>16}  worst deviation 1500 rpm..power band")
    for k, e in ENGINES.items():
        rows = calibrate(e)
        tq, tq_rpm, kw, kw_rpm = peaks(e, rows)
        worst = max(abs(r[1] - target_torque(e, r[0])) / target_torque(e, r[0])
                    for r in dyno(e, rows) if e["t"][0] <= r[0] <= e["p"][1])
        print(f"{k:<12} {e['kw'] * 1.35962:5.0f} PS {e['torque']:4d} Nm  {kw * 1.35962:5.0f} PS {tq:4.0f} Nm"
              f"   {worst * 100:4.1f} %  (torque peak {tq_rpm}, power peak {kw_rpm} rpm)")


if __name__ == "__main__":
    for rel, text in outputs().items():
        path = os.path.join(MOD, rel)
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
    print(f"wrote {len(outputs())} files")
    if "--report" in sys.argv:
        report()
