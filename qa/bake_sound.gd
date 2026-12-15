extends SceneTree
const RATE=22050
var rng:=RandomNumberGenerator.new()
func _init():
	rng.seed=398340
	for key in ["wood","dirt","grass","wet","chirp","swoosh","evade","ice","rain","brook"]:
		assert(ResourceSaver.save(synth(key),"res://assets/audio/"+key+".res")==OK)
	for hz in [391,525,600,675,656,784]:
		assert(ResourceSaver.save(tone(hz,hz in [656,784]),"res://assets/audio/note%d.res"%hz)==OK)
	quit()

func tone(freq:float,finish=false):
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	var raw=PackedByteArray()
	raw.resize(44100 if finish else 20000)
	for j in raw.size()/2:
		var t=j/22050.0
		var v=0.0
		for i in (4 if finish else 2):
			var u=t-i*0.108
			if u>=0: v+=sin(TAU*u*freq*[1.0,1.25,1.5,2.0][i])*exp(-u*9)*minf(1,u*130)
		raw.encode_s16(j*2,int(v*5100))
	wav.data=raw
	return wav

func synth(key:String)->AudioStreamWAV:
	var lengths={"wood":.17,"dirt":.15,"grass":.18,"wet":.23,"chirp":.53,"evade":.25,"swoosh":.21,"ice":.56,"rain":3.8,"brook":4.3}
	var length:float=lengths[key]
	var count:=int(length*RATE)
	var raw:=PackedByteArray()
	raw.resize(count*2)
	var phase:=0.
	var lo:=0.
	var hi:=0.
	var body:=0.
	var wave:=0.
	var next_bubble:=0.
	var bubble:=0.
	var bubble_hz:=800.
	for i in count:
		var t:=i/float(RATE)
		var u:=t/length
		var noise:=rng.randf_range(-1.,1.)
		lo=lerpf(lo,noise,.07)
		hi=lerpf(hi,noise,.44)
		body=lerpf(body,lo,.14)
		var v:=0.
		match key:
			"wood":
				v=(sin(t*TAU*167)*.37+sin(t*TAU*383)*.15+hi*.34)*exp(-t*31.)
			"dirt":
				v=(body*1.2+lo*.41+hi*.55+sin(TAU*(104-t*195)*t)*.24)*exp(-t*24.)
			"grass":
				v=(body*.87+(hi-lo)*.34+lo*.58)*exp(-t*17.)*(.7+.3*sin(t*57))
			"wet","brook","rain":
				if t>=next_bubble:
					next_bubble=t+rng.randf_range(.016,.105)
					bubble_hz=rng.randf_range(390.,1620.)
					bubble=rng.randf_range(.03,.16)
				phase+=TAU*bubble_hz/RATE
				bubble_hz+=.51
				bubble*=.997
				wave=sin(phase)*bubble
				if key=="brook": v=.37*lo+.23*body+.23*wave+.085*hi
				elif key=="rain": v=lo*.28+hi*.156+wave*.13+noise*.038
				else: v=(wave*2.+lo*.6+hi*.53)*exp(-t*10.)
			"chirp":
				var piece:=fposmod(t,.19)/.19
				phase+=TAU*(2070.+sin(piece*PI)*970.-floorf(t/.19)*213.)/RATE
				v=sin(phase)*.166*pow(maxf(0.,sin(piece*PI)),3.)*(1.-u*.44)
			"evade","swoosh":
				v=(lo*.72+body*1.21+hi*.26)*pow(sin(PI*u),2.)
				if key=="swoosh": v+=sin(TAU*t*(740.-u*305.))*.065*sin(u*PI)
			"ice":
				for f in [880.,1320.,2230.]:
					v+=sin(TAU*f*t)*.126*exp(-t*6.)
				v+=hi*.14*exp(-t*8.)
		v*=minf(1.,t*270.)*minf(1.,(length-t)*137.)
		raw.encode_s16(i*2,clampi(roundi(v*30000.),-32500,32500))
	var clip:=AudioStreamWAV.new()
	clip.mix_rate=RATE
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.data=raw
	if key in ["rain","brook"]:
		clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
		clip.loop_end=count
	return clip
