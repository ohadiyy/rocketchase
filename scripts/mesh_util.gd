class_name MeshUtil
extends RefCounted
## Bakes a GLB scene (possibly several mesh nodes with transforms and
## materials) into one ArrayMesh, so it can be drawn with MultiMesh or a plain
## MeshInstance3D. Returns null if the file is missing or unreadable, which
## lets callers fall back to primitives.


static func bake_scene(path: String) -> ArrayMesh:
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = load(path)
	if res == null or not (res is PackedScene):
		return null
	var inst: Node = (res as PackedScene).instantiate()
	if inst == null:
		return null
	var out := ArrayMesh.new()
	_collect(inst, Transform3D.IDENTITY, out)
	inst.free()
	if out.get_surface_count() == 0:
		return null
	return out


static func _collect(node: Node, parent_xf: Transform3D, out: ArrayMesh) -> void:
	var cur := parent_xf
	if node is Node3D:
		cur = parent_xf * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mesh := mi.mesh
		if mesh != null:
			for s in range(mesh.get_surface_count()):
				var arrays := mesh.surface_get_arrays(s)
				if arrays.is_empty():
					continue
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
				var nb := cur.basis.inverse().transposed()
				for i in range(verts.size()):
					verts[i] = cur * verts[i]
				if norms.size() == verts.size():
					for i in range(norms.size()):
						norms[i] = (nb * norms[i]).normalized()
				arrays[Mesh.ARRAY_VERTEX] = verts
				if norms.size() > 0:
					arrays[Mesh.ARRAY_NORMAL] = norms
				arrays[Mesh.ARRAY_TANGENT] = null
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				var mat := mi.get_active_material(s)
				if mat != null:
					out.surface_set_material(out.get_surface_count() - 1, mat)
	for c in node.get_children():
		_collect(c, cur, out)
