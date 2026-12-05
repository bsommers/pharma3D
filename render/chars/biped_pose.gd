class_name BipedPose
extends RefCounted
## Port of clubpharmacy src/art/biped.js bipedPose(): one pose table for every humanoid so timing matches the 2D original.
## Angles in radians; 0 = limb hanging straight down; positive = swung FORWARD (toward the facing direction).
## arm_f/arm_b = [shoulder, elbow], leg_f/leg_b = [hip, knee]. In 3D, "f" (front) is the right side (the punching arm).
## bob is in sim px (x0.01 -> metres), lean/head rad (+ forward), lie 0..1 (lying on back), spin rad (about the up axis).

const POSES := ["idle", "walk", "attack1", "attack2", "attack3", "jump", "jumpAttack", "hurt", "down", "getup", "ko",
	"special", "throw", "taunt", "calm", "enter"]


static func osc(t: float, hz := 1.0, ph := 0.0) -> float:
	return sin((t * hz + ph) * PI * 2.0)


static func ease01(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


static func pose(name: String, phase := 0.0, t := 0.0) -> Dictionary:
	var p := {"bob": 0.0, "lean": 0.0, "head": 0.0, "arm_f": [0.1, -0.2], "arm_b": [-0.1, -0.2],
		"leg_f": [0.0, 0.0], "leg_b": [0.0, 0.0], "lie": 0.0, "spin": 0.0}
	var ph := clampf(phase, 0.0, 1.0)
	match name:
		"walk":
			var w := osc(t, 1.8)
			p.leg_f = [0.45 * w, -0.35 * maxf(0.0, -w) - 0.1]
			p.leg_b = [-0.45 * w, -0.35 * maxf(0.0, w) - 0.1]
			p.arm_f = [-0.4 * w, -0.4]
			p.arm_b = [0.4 * w, -0.4]
			p.bob = absf(osc(t, 3.6)) * 3.0
			p.lean = 0.06
		"attack1", "attack2":
			var k: float = -ease01(ph / 0.3) * 0.5 if ph < 0.3 else (1.0 if ph < 0.55 else 1.0 - ease01((ph - 0.55) / 0.45))
			var arm := [0.3 + 1.25 * maxf(0.0, k), -0.9 * (1.0 - maxf(0.0, k))]
			if name == "attack1":
				p.arm_f = arm
			else:
				p.arm_b = arm
			p.lean = 0.15 * k
			p.leg_f = [0.3, -0.1]
			p.leg_b = [-0.3, -0.1]
		"attack3":
			var k: float = -ease01(ph / 0.35) if ph < 0.35 else (1.0 if ph < 0.6 else 1.0 - ease01((ph - 0.6) / 0.4))
			p.arm_f = [0.2 + 1.9 * maxf(0.0, k) - 0.8 * maxf(0.0, -k), -0.3]
			p.arm_b = [-0.3, -0.6]
			p.lean = 0.25 * k
			p.bob = 4.0 * maxf(0.0, k)
			p.leg_f = [0.5, -0.2]
			p.leg_b = [-0.4, -0.1]
		"jump":
			p.leg_f = [0.5, -1.0]
			p.leg_b = [-0.2, -0.9]
			p.arm_f = [-0.9, -0.6]
			p.arm_b = [-1.1, -0.5]
		"jumpAttack":
			p.leg_f = [1.3, -0.15]
			p.leg_b = [-0.3, -1.1]
			p.arm_f = [-0.6, -0.8]
			p.arm_b = [-1.0, -0.6]
			p.lean = -0.2
		"hurt":
			var k := 1.0 - ph
			p.lean = -0.35 * k
			p.head = -0.3 * k
			p.arm_f = [-0.6 * k, -0.5]
			p.arm_b = [-0.8 * k, -0.4]
		"down", "ko":
			p.lie = 1.0
			p.arm_f = [-2.4, 0.0]
			p.arm_b = [-2.6, 0.0]
			p.leg_f = [0.2, 0.0]
			p.leg_b = [-0.1, 0.0]
		"getup":
			p.lie = 1.0 - ease01(ph)
			p.leg_f = [0.8 * (1.0 - ph), -1.2 * (1.0 - ph)]
			p.arm_f = [0.6, -0.4]
		"special":
			p.spin = ph * PI * 4.0
			p.arm_f = [1.57, 0.0]
			p.arm_b = [-1.57, 0.0]
			p.bob = 6.0 * sin(ph * PI)
		"throw":
			var k: float = -ease01(ph / 0.4) if ph < 0.4 else 1.0 - ease01((ph - 0.4) / 0.6) * 0.6
			p.arm_f = [0.4 + 1.6 * k, -0.5]
			p.lean = 0.1 * k
		"taunt":
			p.arm_f = [2.6, -0.4 + 0.4 * osc(t, 3.0)]
			p.arm_b = [-0.2, -1.6]
			p.head = 0.15 * osc(t, 2.0)
			p.bob = 2.0 * absf(osc(t, 2.0))
		"calm":
			p.arm_f = [0.9, -1.8]
			p.arm_b = [0.9, -1.8]
			p.head = -0.1
			p.bob = 3.0 * absf(osc(t, 1.5))
		_:
			p.bob = 1.5 * osc(t, 0.6)
			p.arm_f = [0.12 + 0.03 * osc(t, 0.6), -0.25]
			p.arm_b = [-0.1, -0.25]
	return p
