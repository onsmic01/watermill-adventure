extends SubViewport
# Orthographic atlas. The threshold at (787,782) maps to z=4.83, y=.92.
const ORIGIN=Vector2(836,513)
const SPAN=1144.
const OUTLINE=[
 [380,566,454,252,498,258,492,191,502,173,516,174,516,164,532,153,543,157,556,143,574,142,586,104,587,35,592,29,597,39,593,46,620,53,655,65,686,65,703,78,720,81,709,86,686,78,696,90,720,105,683,94,645,95,594,86,595,106,613,144,631,143,636,160,649,153,674,167,677,183,690,183,696,199,689,246,680,252,678,279,835,299,850,268,859,260,865,269,865,278,890,305,1103,333,1103,295,1095,289,1096,273,1111,244,1178,253,1170,294,1173,319,1171,343,1315,364,1313,380,1283,380,1285,534,1294,536,1294,564,1186,836,1130,828,1129,866,1118,868,1117,829,992,815,989,855,981,854,983,819,970,817,968,807,895,799,884,832,864,829,850,866,675,841,688,809,669,807,670,770,603,761,588,791,538,785,531,793,503,787,503,751,491,752,492,772,477,784,457,779,452,772,434,779,418,771,412,752,415,740,397,740,404,572],
]
func mount(source:Texture2D):
	size=Vector2i(1536,1536)
	transparent_bg=true
	disable_3d=true
	render_target_update_mode=SubViewport.UPDATE_ONCE
	for path in OUTLINE:
		var points:=PackedVector2Array()
		for i in range(0,path.size(),2):
			points.append(Vector2(path[i],path[i+1]))
		var panel:=Polygon2D.new()
		panel.texture=source
		panel.polygon=points
		panel.uv=points
		panel.scale=Vector2(size)/SPAN
		panel.position=Vector2(size)*.5-ORIGIN*panel.scale
		add_child(panel)

