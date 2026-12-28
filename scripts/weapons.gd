class_name Weapons
extends RefCounted
## Waffen und Geräte. Ursprung = Griffpunkt. Stäbe/Schläger zeigen nach +Y, Flinte/Lampe nach +Z.

static func build(kind: String, skin := 0) -> Node3D:
	var n := Node3D.new()
	match kind:
		"bat":
			# Season-Skins: Holz, Blutig, Neon, Gold
			var wood: Material = Tex.skinned("planks", Color(0.62, 0.43, 0.24), 3.0, 0.45)
			if skin == 1:
				wood = Tex.skinned("planks", Color(0.36, 0.06, 0.04), 3.0, 0.25)
			elif skin == 2:
				wood = B.mat(Color(0.1, 1.0, 0.75), 0.3, 1.3)
			elif skin == 3:
				wood = B.mat(Color(1.0, 0.76, 0.28), 0.22, 0.0, 0.0, 1.0)
			Figure.loft(n, [[-0.11, 0.022, 0.022], [-0.08, 0.016, 0.016], [0.12, 0.017, 0.017], [0.36, 0.034, 0.034], [0.6, 0.038, 0.038], [0.66, 0.03, 0.03]], wood)
			var tape := B.mat(Color(0.05, 0.05, 0.06), 0.8)
			for i in 6:
				B.cyl(n, Vector3(0, -0.075 + i * 0.026, 0), 0.0185, 0.016, tape)
		"shotgun":
			var steel := B.mat(Color(0.12, 0.12, 0.14), 0.28, 0.0, 0.0, 0.9)
			var wood := Tex.skinned("planks", Color(0.42, 0.24, 0.12), 3.0, 0.4)
			for x in [-0.019, 0.019]:
				var barrel := B.cyl(n, Vector3(x, 0.035, 0.36), 0.017, 0.62, steel)
				barrel.rotation.x = PI * 0.5
			B.box(n, Vector3(0, 0.015, 0.05), Vector3(0.055, 0.07, 0.16), steel, false)
			B.box(n, Vector3(0, -0.012, 0.3), Vector3(0.062, 0.04, 0.2), wood, false)
			var stock := B.box(n, Vector3(0, -0.035, -0.17), Vector3(0.045, 0.085, 0.3), wood, false)
			stock.rotation.x = -0.18
			B.box(n, Vector3(0, -0.035, 0.03), Vector3(0.012, 0.012, 0.07), steel, false)
		"staff_devil":
			var black := B.mat(Color(0.05, 0.005, 0.0), 0.28, 0.0, 0.0, 0.6)
			var glow := B.mat(Color(1.0, 0.13, 0.0), 0.4, 3.0)
			B.cyl(n, Vector3(0, 0.05, 0), 0.019, 1.5, black)
			for i in 7:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.018
				ring.outer_radius = 0.026
				B.mesh(n, ring, Vector3(0, -0.1 + i * 0.1, 0), black).rotation = Vector3(0.35, i * 0.9, 0)
			B.ball(n, Vector3(0, 0.82, 0), 0.05, B.mat(Color(0.75, 0.68, 0.52), 0.5)).scale = Vector3(1.0, 1.05, 1.0)
			for x in [-0.018, 0.018]:
				B.ball(n, Vector3(x, 0.83, 0.042), 0.012, glow)
			B.box(n, Vector3(0, 0.89, 0), Vector3(0.22, 0.025, 0.025), black, false)
			for x in [-0.1, 0.0, 0.1]:
				var h := 0.24 if x == 0.0 else 0.17
				B.cyl(n, Vector3(x, 0.9 + h * 0.5, 0), 0.016, h, glow, 0.0)
			B.cyl(n, Vector3(0, -0.74, 0), 0.0, 0.09, black, 0.022)
			B.light(n, Vector3(0, 1.0, 0), Color(1.0, 0.22, 0.05), 0.5, 2.4)
		"staff_god":
			var gold := B.mat(Color(1.0, 0.76, 0.28), 0.22, 0.0, 0.0, 1.0)
			var light := B.mat(Color(1.0, 0.93, 0.7), 0.2, 2.2)
			B.cyl(n, Vector3(0, 0.05, 0), 0.018, 1.55, gold)
			for y in [-0.68, -0.12, 0.14, 0.72, 0.8]:
				B.cyl(n, Vector3(0, y, 0), 0.028, 0.028, gold)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.1
			ring.outer_radius = 0.125
			B.mesh(n, ring, Vector3(0, 0.98, 0), gold).rotation.x = PI * 0.5
			var crystal := B.ball(n, Vector3(0, 0.98, 0), 0.045, light)
			crystal.scale = Vector3(0.8, 1.5, 0.8)
			for i in 8:
				var a := TAU * i / 8.0
				var ray := B.cyl(n, Vector3(sin(a) * 0.155, 0.98 + cos(a) * 0.155, 0), 0.009, 0.07, gold, 0.0)
				ray.rotation.z = -a
			for side in [-1.0, 1.0]:
				for i in 4:
					var feather := B.box(n, Vector3(side * (0.05 + i * 0.028), 0.8 + i * 0.022, 0), Vector3(0.012, 0.13 - i * 0.02, 0.006), gold, false)
					feather.rotation.z = -side * (0.7 + i * 0.12)
			B.light(n, Vector3(0, 0.98, 0.05), Color(1.0, 0.85, 0.5), 0.45, 2.6)
		"cleaver":
			var steel := Tex.skinned("metal", Color(0.62, 0.64, 0.68), 4.0, 0.45)
			B.box(n, Vector3(0, 0.02, 0), Vector3(0.032, 0.17, 0.04), Tex.skinned("planks", Color(0.22, 0.12, 0.07), 3.0), false)
			B.box(n, Vector3(0, 0.25, 0.045), Vector3(0.008, 0.3, 0.14), steel, false)
			B.box(n, Vector3(0.0, 0.34, 0.075), Vector3(0.01, 0.11, 0.07), B.mat(Color(0.2, 0.005, 0.0), 0.1), false)
		"axe":
			var steel := Tex.skinned("metal", Color(0.55, 0.57, 0.6), 4.0, 0.45)
			var wood := Tex.skinned("planks", Color(0.4, 0.2, 0.1), 3.0, 0.5)
			B.cyl(n, Vector3(0, 0.3, 0), 0.02, 0.95, wood)
			B.box(n, Vector3(0, 0.71, 0.09), Vector3(0.035, 0.13, 0.17), steel, false)
			B.box(n, Vector3(0, 0.71, 0.2), Vector3(0.012, 0.24, 0.07), steel, false)
			B.box(n, Vector3(0, 0.74, 0.225), Vector3(0.014, 0.17, 0.025), B.mat(Color(0.2, 0.005, 0.0), 0.1), false)
		"torch":
			var metal := B.mat(Color(0.08, 0.08, 0.09), 0.35, 0.0, 0.0, 0.8)
			B.cyl(n, Vector3(0, 0, 0.03), 0.02, 0.16, metal).rotation.x = PI * 0.5
			B.cyl(n, Vector3(0, 0, 0.12), 0.02, 0.04, metal, 0.031).rotation.x = PI * 0.5
			B.cyl(n, Vector3(0, 0, 0.142), 0.027, 0.004, B.mat(Color(1.0, 0.96, 0.85), 0.2, 4.0)).rotation.x = PI * 0.5
	return n
