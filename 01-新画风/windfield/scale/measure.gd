extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	for who in ["Luna","Rowan"]:
		var model=load("res://heroes/"+who+"-Quest.glb").instantiate()
		root.add_child(model)
		model.scale=Vector3.ONE*1.65
		var anim=model.find_children("*","AnimationPlayer")[0]
		anim.play("Idle")
		anim.advance(0)
		anim.pause()
		var rig=model.find_children("*","Skeleton3D")[0]
		if who=="Luna":
			for bone in ["Head","Hand.L","Hand.R"]:
				rig.set_bone_pose_scale(rig.find_bone(bone),Vector3.ONE*(0.9025 if bone=="Head" else 0.9))
		await process_frame
		await process_frame
		var lo=100.
		var hi=-100.
		for part in model.find_children("*","MeshInstance3D"):
			var skin=part.skin
			var transforms=[]
			for j in skin.get_bind_count():
				var id=skin.get_bind_bone(j)
				if id<0: id=rig.find_bone(skin.get_bind_name(j))
				assert(id>=0)
				transforms.append(rig.global_transform*rig.get_bone_global_pose(id)*skin.get_bind_pose(j))
			for i in part.mesh.get_surface_count():
				var a=part.mesh.surface_get_arrays(i)
				var vs=a[0]
				var bones=a[Mesh.ARRAY_BONES]
				var weights=a[Mesh.ARRAY_WEIGHTS]
				var n=int(weights.size()/vs.size())
				for k in vs.size():
					var p=Vector3.ZERO
					for j in n:
						var t=k*n+j
						p+=(transforms[bones[t]]*vs[k])*weights[t]
					lo=min(lo,p.y)
					hi=max(hi,p.y)
		print(who," ",lo," ",hi," H=",hi-lo)
		model.queue_free()
	quit()
