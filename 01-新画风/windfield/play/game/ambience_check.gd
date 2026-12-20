extends SceneTree

# Run with --script res://ambience_check.gd and FIELD_REVIEW pointing to an output folder.
var field
var output:=OS.get_environment("FIELD_REVIEW")
var capture:=AudioEffectCapture.new()
var steps:=0
var splashes:=0
var entries:=0
var expected:=-1
var top_speed:=0.

func _initialize():
	run.call_deferred()

func snapshot(tag:String):
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var result:=image.save_png(output.path_join(tag+".png"))
	assert(result==OK)

func measure(tag:String):
	var frames:=capture.get_buffer(capture.get_frames_available())
	var peak:=0.
	var energy:=0.
	for frame in frames:
		peak=maxf(peak,absf(frame.x))
		energy+=frame.length_squared()
	print("AUDIO ",tag," frames=",frames.size()," peak=",peak," rms=",sqrt(energy/maxi(1,frames.size()*2)))
	assert(frames.size()>1000 and peak>.005 and peak<1.)
	var pcm:=PackedByteArray()
	pcm.resize(frames.size()*2)
	for i in frames.size(): pcm.encode_s16(i*2,roundi(frames[i].x*32767.))
	var recording:=AudioStreamWAV.new()
	recording.format=AudioStreamWAV.FORMAT_16_BITS
	recording.mix_rate=roundi(AudioServer.get_mix_rate())
	recording.data=pcm
	var result:=recording.save_to_wav(output.path_join(tag+".wav"))
	assert(result==OK)
	capture.clear_buffer()

func on_contact(depth:float,speed:float,entry:bool,at:Vector2):
	top_speed=maxf(top_speed,speed)
	var audio=field.foley
	var sample=audio.feet[posmod(audio.voice-1,audio.feet.size())].stream
	if expected>=0:
		assert(sample in audio.BANKS[expected],"Unexpected footstep at "+str(at))
	if depth>.016: assert(sample in audio.SPLASHES)
	if depth>.016: splashes+=1
	else: steps+=1
	if entry: entries+=1

func check_surfaces():
	var audio=field.foley
	var town:Vector2=field.Land.TOWN
	assert(audio.surface_at(town+Vector2(-42,-4))==audio.Surface.WOOD)
	for x in [-1,1]:
		for y in [-1,1]:
			assert(audio.surface_at(town+Vector2(16*x,16*y))==audio.Surface.WOOD)
			assert(audio.surface_at(town+Vector2(6.3*x,16*y))==audio.Surface.STONE)
	assert(audio.surface_at(Vector2(181,-45))==audio.Surface.STONE)
	assert(audio.surface_at(Vector2(191,-45))==audio.Surface.GRASS)
	var starts=[Vector2(-24,-39),Vector2(-22,-16),Vector2(-7,0)]
	for material in 3:
		for running in [false,true]:
			field.p=town+starts[material]
			field.follow=field.p
			field.land.previous_feet=field.p
			await create_timer(.48).timeout
			var shift:=InputEventKey.new()
			shift.keycode=KEY_SHIFT
			shift.pressed=running
			Input.parse_input_event(shift)
			await process_frame
			var before:=steps
			top_speed=0.
			expected=material
			capture.clear_buffer()
			Input.action_press("ui_right")
			await create_timer(1.45).timeout
			Input.action_release("ui_right")
			var release:=InputEventKey.new()
			release.keycode=KEY_SHIFT
			Input.parse_input_event(release)
			await process_frame
			assert(steps-before>=2 and splashes==0)
			assert((top_speed>6.)==running)
			measure(["grass","wood","stone"][material]+("_run" if running else "_walk"))
			expected=-1
			var stopped:=steps
			await create_timer(.48).timeout
			assert(stopped==steps)
	print("SURFACES grass, wood, stone walk and run OK")

func run():
	assert(not output.is_empty())
	field=load("res://field.tscn").instantiate()
	root.add_child(field)
	field.cycle.frozen=true
	field.message_time=0.
	field.land.footfall.connect(on_contact)
	field.cycle.hour=12.
	field.weather.select_mode(8)
	field.weather.advance(3.,1.,field.p,field.camera)
	for i in 6: await process_frame
	assert(field.weather.beams.visible)
	await snapshot("panorama")
	field.admin_apply(2,720,8)
	for i in 6: await process_frame
	await snapshot("sunny")
	field.cycle.hour=22.
	field.cycle.rng.seed=392
	for i in 6: await process_frame
	assert(not field.weather.beams.visible)
	await snapshot("night")
	var cycle=field.cycle
	var vanished:={}
	var returned:={}
	var turns:={}
	var moved:={}
	var goals:={}
	for tick in 360:
		for i in cycle.flights.size():
			var f=cycle.flights[i]
			if goals.has(i) and goals[i]!=f.goal: turns[i]=true
			goals[i]=f.goal
			if cycle.lights[i].visible and f.velocity.length()>.3: moved[i]=true
			if f.rest>0.:
				assert(not cycle.lights[i].visible)
				vanished[i]=true
			elif vanished.has(i) and cycle.lights[i].visible: returned[i]=true
		cycle.advance(.05,field.camera,field.p,true)
		if tick==36: await snapshot("night_later")
	assert(vanished.size()==9 and returned.size()==9 and turns.size()==9 and moved.size()==9)
	cycle.rainfall=1.
	cycle.advance(.05,field.camera,field.p,true)
	for light in cycle.lights: assert(not light.visible)
	print("FLIGHTS moved=",moved.size()," turns=",turns.size()," vanished=",vanished.size()," returned=",returned.size()," rain suppression OK")
	field.cycle.hour=12.
	field.weather.select_mode(1)
	field.weather.advance(3.,1.,field.p,field.camera)
	capture.buffer_length=5.
	AudioServer.add_bus_effect(0,capture)
	await create_timer(.15).timeout
	capture.clear_buffer()
	field.test_key(KEY_M)
	assert(field.foley.page.playing and field.map_open)
	await create_timer(.85).timeout
	measure("page")
	field.test_key(KEY_M)
	assert(not field.foley.page.playing and not field.map_open)
	await create_timer(.45).timeout
	assert(steps==0 and splashes==0)
	await check_surfaces()
	var channel=field.Land.River.section(8.)
	field.p=Vector2(channel.x-channel.y-.15,8.)
	field.follow=field.p
	await process_frame
	capture.clear_buffer()
	Input.action_press("ui_right")
	for i in 600:
		await process_frame
		if field.foley.level>.94: break
	Input.action_release("ui_right")
	assert(entries==1 and splashes>=1 and field.foley.water.playing)
	measure("wading")
	await create_timer(.85).timeout
	capture.clear_buffer()
	await create_timer(.65).timeout
	assert(field.foley.level>.9 and field.foley.water.playing)
	measure("submerged")
	field.admin_apply(2,720,1)
	await create_timer(.6).timeout
	assert(not field.foley.water.playing)
	print("AMBIENCE OK steps=",steps," splashes=",splashes," water faded")
	quit()
