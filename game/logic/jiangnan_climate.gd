extends RefCounted
# 1 real second = 6 game minutes. Manual channels stay fixed until Space.
enum WeatherKind { CLOUD, RAIN, MIST, SUN }
const NAMES=["阴","雨","雾","晴"]
const HOURS=[10.,17.75,22.,5.75]
const PERIOD=48.
const DAY=240.
var hour:=10.
var target:=-1.
var manual_time:=false
var manual_weather:=false
var preset:=0
var weather:int=WeatherKind.SUN
var interval:=0.
# x = rain, y = fog, z = direct sun
var sky:=Vector3.BACK
var night:=0.
var gold:=0.

# x 为太阳偏角对应的水平投影系数，y 为地平线上方的相对高度。
func sunlight()->Vector2:
	var angle:=(hour-6.)*PI/12.
	return Vector2(cos(angle),maxf(0.,sin(angle)))

func next_light():
	manual_time=true
	preset=(preset+1)%HOURS.size()
	target=HOURS[preset]

func next_weather(manual:=true):
	manual_weather=manual
	interval=0.
	weather=(weather+1)%NAMES.size()

func resume():
	manual_time=false
	manual_weather=false
	target=-1.
	interval=0.

func tick(dt:float):
	tick_time(dt)
	tick_weather(dt)

func tick_time(dt:float):
	if not manual_time:
		hour=fposmod(hour+24.*dt/DAY,24.)
		preset=0 if hour<16. and hour>=8. else (1 if hour>=16. and hour<19. else (3 if hour>=4. and hour<8. else 2))
	elif target>=0.:
		var to_hour:=fposmod(target-hour,24.)
		if to_hour<=dt*6.:
			hour=target
			target=-1.
		else: hour=fposmod(hour+dt*6.,24.)
	var noon_distance:=absf(hour-12.)
	night=smoothstep(4.9,7.7,noon_distance)
	gold=1.-smoothstep(.0,1.95,absf(noon_distance-6.))

func tick_weather(dt:float):
	if not manual_weather:
		interval+=dt
		if interval>=PERIOD: next_weather(false)
	var desired:=Vector3(float(weather==WeatherKind.RAIN),float(weather==WeatherKind.MIST),float(weather==WeatherKind.SUN))
	for i in 3:
		sky[i]=move_toward(sky[i],desired[i],dt*(.62 if manual_weather else .18))

func outdoor_light()->Color:
	return Color.WHITE.lerp(Color("ffcf99"),gold*.42).lerp(Color("798cb6"),night)

func clock_text()->String:
	var minutes:=floori(hour*60.)
	return "%02d:%02d"%[minutes/60,minutes%60]
