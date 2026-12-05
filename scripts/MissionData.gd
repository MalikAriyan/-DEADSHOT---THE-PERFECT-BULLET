class_name MissionData
extends RefCounted

## Static catalog for all 5 missions in DEADSHOT — ONE PERFECT BULLET.

const WEAPON_STANDARD := {
	"id": "m40_standard",
	"name": "M40-A5 Tactical",
	"sway_mult": 1.0,
	"muzzle_velocity": 320.0,
	"wind_mult": 1.0,
	"unlock_desc": "Standard Issue Bolt-Action",
}

const WEAPON_VALKYRIE := {
	"id": "m24_valkyrie",
	"name": "M24-Valkyrie",
	"sway_mult": 0.78,
	"muzzle_velocity": 340.0,
	"wind_mult": 0.92,
	"unlock_desc": "Reduced breathing sway (-22%)",
}

const WEAPON_PHANTOM := {
	"id": "csr99_phantom",
	"name": "CSR-99 Phantom",
	"sway_mult": 0.72,
	"muzzle_velocity": 385.0,
	"wind_mult": 0.76,
	"unlock_desc": "High muzzle velocity & -24% wind drift",
}

const WEAPON_LAUNCHER := {
	"id": "at4_launcher",
	"name": "AT-4 PHANTOM LAUNCHER",
	"sway_mult": 0.85,
	"muzzle_velocity": 190.0,
	"wind_mult": 0.65,
	"unlock_desc": "Tactical Anti-Armor Rocket Launcher (Level 5 Finale)",
}

const MISSIONS: Array[Dictionary] = [
	{
		"index": 0,
		"code": "M-01",
		"num": "01",
		"title": "COLD ZERO",
		"location": "Alpine",
		"duration_label": "3–4m",
		"scene": "res://scenes/missions/Mission01.tscn",
		"ammo": 2,
		"wind_mps": 2.0, # Positive = East (Right), Negative = West (Left)
		"distance_m": 140,
		"par_time": 20.0,
		"hard_timer": 0.0,
		"target_label": "Command Target (Crimson Vest)",
		"target_color_hex": "#DC2626",
		"intel_hint": "CRIMSON ARMORED VEST • BESIDE RADIO MAST",
		"directive": "Neutralize the crimson-vested Command Target beside the radio mast.",
		"briefing": "Vesper, welcome back. Calibrate your optics on the alpine ridge range. Watch the crosswind flags—one breath, one round.",
		"ambience": "alpine",
		"unlock_weapon": "",
		"sweep_arc_deg": 18.0,
		"sweep_speed": 0.55,
	},
	{
		"index": 1,
		"code": "M-02",
		"num": "02",
		"title": "RED TIE PROTOCOL",
		"location": "Desert",
		"duration_label": "5–6m",
		"scene": "res://scenes/missions/Mission02.tscn",
		"ammo": 3,
		"wind_mps": -5.0,
		"distance_m": 185,
		"par_time": 25.0,
		"hard_timer": 0.0,
		"target_label": "Syndicate Courier (Red Tie & Case)",
		"target_color_hex": "#EF4444",
		"intel_hint": "RED TIE + SILVER BRIEFCASE • AVOID YELLOW MECHANICS",
		"directive": "Eliminate the Courier wearing a bright red tie and carrying a silver briefcase. Do NOT hit fuel mechanics.",
		"briefing": "Spectre-9 tracked the Courier to Sector 4 refueling outpost. Identify the red tie and silver briefcase among the crew.",
		"ambience": "desert",
		"unlock_weapon": "m24_valkyrie",
		"sweep_arc_deg": 21.0,
		"sweep_speed": 0.62,
	},
	{
		"index": 2,
		"code": "M-03",
		"num": "03",
		"title": "MISTWATCH",
		"location": "Forest",
		"duration_label": "7–8m",
		"scene": "res://scenes/missions/Mission03.tscn",
		"ammo": 4,
		"wind_mps": 4.0,
		"distance_m": 210,
		"par_time": 30.0,
		"hard_timer": 0.0,
		"target_label": "Recon Specialist (Red Beacon)",
		"target_color_hex": "#EF4444",
		"intel_hint": "BLINKING RED BEACON • RADAR WATCHTOWER",
		"directive": "Wait for the Recon Specialist to pause at the open radar dish. Wooden cover blocks bullets.",
		"briefing": "Heavy mist is rolling through the pines. Their mobile spotter patrols the radar catwalk—time your release in the clearing.",
		"ambience": "forest",
		"unlock_weapon": "",
		"sweep_arc_deg": 20.0,
		"sweep_speed": 0.64,
	},
	{
		"index": 3,
		"code": "M-04",
		"num": "04",
		"title": "DARK CIRCUIT",
		"location": "Thermal Night",
		"duration_label": "10–12m",
		"scene": "res://scenes/missions/Mission04.tscn",
		"ammo": 5,
		"wind_mps": -7.0,
		"distance_m": 240,
		"par_time": 35.0,
		"hard_timer": 0.0,
		"target_label": "Chief Saboteur (Thermal Signature)",
		"target_color_hex": "#F59E0B",
		"intel_hint": "FLIR YELLOW-ORANGE HEAT SIGNATURE • SUBSTATION",
		"directive": "Track the Saboteur's bright thermal heat signature across the transformer bays under sweeping searchlights.",
		"briefing": "Power grid is dark; searchlights sweep the catwalks. Lock onto the Saboteur's FLIR heat signature and sever the relay.",
		"ambience": "night",
		"unlock_weapon": "csr99_phantom",
		"sweep_arc_deg": 22.0,
		"sweep_speed": 0.68,
	},
	{
		"index": 4,
		"code": "M-05",
		"num": "05",
		"title": "IRON CONVOY",
		"location": "Desert Sunset",
		"duration_label": "13–15m",
		"scene": "res://scenes/missions/Mission05.tscn",
		"ammo": 5,
		"wind_mps": -11.0,
		"distance_m": 385,
		"par_time": 45.0,
		"hard_timer": 60.0,
		"target_label": "Center VIP Armored Truck",
		"target_color_hex": "#F59E0B",
		"intel_hint": "LAUNCH ROCKET AT CENTER VIP ARMORED TRUCK",
		"directive": "Launch a rocket at the CENTER VIP armored truck (crimson-amber beacon) before extraction. Avoid wasting rockets on escort trucks!",
		"briefing": "Final contract, Vesper. Grab the AT-4 Phantom Launcher—lead against the 11 m/s west crosswind and vaporize the CENTER VIP armored truck.",
		"ambience": "summit",
		"unlock_weapon": "",
		"sweep_arc_deg": 16.0,
		"sweep_speed": 0.72,
	},
]

static func get_mission(index: int) -> Dictionary:
	var clamped := clampi(index, 0, MISSIONS.size() - 1)
	return MISSIONS[clamped]

static func get_mission_count() -> int:
	return MISSIONS.size()

static func get_weapon_for_unlocked(highest_completed: int) -> Dictionary:
	# Mission 2 completed (index >= 1) -> M24-Valkyrie
	# Mission 4 completed (index >= 3) -> CSR-99 Phantom
	if highest_completed >= 3:
		return WEAPON_PHANTOM
	if highest_completed >= 1:
		return WEAPON_VALKYRIE
	return WEAPON_STANDARD
