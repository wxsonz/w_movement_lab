extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")


static func add(acc: MeshAcc, profile: PackedVector2Array, seg: int, kind: String,
		xf := Transform3D.IDENTITY) -> PackedVector3Array:
	var n := profile.size()
	var nrm := PackedVector2Array()
	for i in n:
		var a := profile[maxi(i - 1, 0)]
		var b := profile[mini(i + 1, n - 1)]
		var t := (b - a).normalized()
		nrm.append(Vector2(t.y, -t.x))
	var pts := PackedVector3Array()
	var rows: Array[PackedVector3Array] = []
	var facing: Array[PackedVector3Array] = []
	for i in n:
		var row := PackedVector3Array()
		var out := PackedVector3Array()
		for s in seg + 1:
			var ang := TAU * float(s) / float(seg)
			var c := cos(ang)
			var sn := sin(ang)
			var p := xf * Vector3(profile[i].x * c, profile[i].y, profile[i].x * sn)
			var q := (xf.basis * Vector3(nrm[i].x * c, nrm[i].y, nrm[i].x * sn)).normalized()
			row.append(p)
			out.append(q)
			if s < seg:
				pts.append(p)
		rows.append(row)
		facing.append(out)
	for i in n - 1:
		if profile[i].x <= 1e-4 and profile[i + 1].x <= 1e-4:
			continue
		var low := rows[i]
		var high := rows[i + 1]
		var low_n := facing[i]
		var high_n := facing[i + 1]
		for s in seg:
			acc.tri(kind, low[s], high[s], high[s + 1], low_n[s], high_n[s], high_n[s + 1])
			acc.tri(kind, low[s], high[s + 1], low[s + 1], low_n[s], high_n[s + 1], low_n[s + 1])
	return pts
