const sharp=require('sharp'),fs=require('fs'),{chromium}=require('playwright');
(async()=>{
let dims=[[223,122,1474,840,9.6],[342,73,1236,924,14.6],[436,96,1048,879,8.2],[182,301,1560,602,5.36],[337,196,1243,845,5.36],[544,205,832,693,17]]
let imgs=[]
for(let [i,[left,top,width,height,size]] of dims.entries()){
let buf=await sharp('view'+i+'.png').extract({left,top,width,height}).png().toBuffer()
fs.writeFileSync('Kit/Plate-0'+(i+1)+'.png',buf)
imgs.push('data:image/png;base64,'+buf.toString('base64'))
}
fs.copyFileSync('view5.png','Kit/Camera-42.png')
let html=`<!DOCTYPE html><meta charset="utf-8"><style>
*{box-sizing:border-box}body{margin:0;width:1920px;height:1370px;background:#f6f2e7;color:#213e3e;font:24px "Microsoft YaHei";position:relative}div,img{position:absolute}h1{font-size:54px;letter-spacing:3px;margin:0 0 12px}b{color:#aa522d;font-size:22px;letter-spacing:2px}strong{font-size:30px}small{font-size:22px;color:#55716b} .badge{background:#204746;color:#fff4d9;border-radius:9px;padding:20px 32px;right:66px;top:46px;line-height:1.6}.label{text-align:center;line-height:1.6}.shadow{background:#7c694a26;filter:blur(6px);border-radius:50%;height:18px}
</style><div style="left:68px;top:40px"><h1>风吹原　建筑比例图鉴</h1><small>东岸人物参考　 /　 正立面同尺　 /　 1 格 = 1 场景单位</small></div>
<div class="badge">露娜　2.715　　罗文　2.986<br>设计参考身高　 H = 3.000</div>
<div style="top:205px;left:80px;width:1780px;height:552px;background:repeating-linear-gradient(to top,#dcdace 0 1px,transparent 1px 46px);border-bottom:2px solid #8d9b89"></div>`
for(let i=0;i<=12;i+=3)html+='<div style="right:1852px;top:'+(740-i*46)+'px;color:#73867f">'+i+'</div>'
function add(i,x,y,w,title,subtitle){
let width=w||dims[i][2]*dims[i][4]/1080*46
html+='<div class="shadow" style="width:'+width*.88+'px;left:'+(x-width*.44)+'px;top:'+(y-9)+'px"></div><img src="'+imgs[i]+'" style="left:'+(x-width/2)+'px;bottom:'+(1370-y)+'px;width:'+width+'px"><div class="label" style="left:'+(x-300)+'px;top:'+(y+24)+'px;width:600px"><strong>'+title+'</strong><br><small>'+subtitle+'</small></div>'}
add(0,397,757,0,'01　单层民居','墙身 10.8 × 7.8　·　层高 4.5')
add(1,1100,757,0,'02　双层旅店','墙身 14.4 × 10.0　·　两层共 9.0')
add(2,1670,757,0,'03　院门','柱脚净宽 4.40　·　梁下高 4.26')
html+='<div style="left:1514px;top:301px;line-height:1.8;border-left:4px solid #bc6038;padding-left:18px"><b>住户门框</b><br>宽 2.16　高 3.66<br><small>扣除门槛余高 3.52</small></div><div style="left:65px;top:903px;width:1790px;border-top:1px solid #acb5a2;padding-top:20px"><b>局部放大　 /　 分图独立缩放</b></div>'
add(3,351,1190,488,'04　木围栏','全宽 4.56　·　柱顶高 1.61')
add(4,935,1190,315,'05　四级石阶','每级高 0.27　·　进深 0.54')
add(5,1540,1190,326,'06　民居视角检查','正交俯角 42°　·　相机尺寸 17')
html+='<div style="bottom:20px;left:66px"><small>比例样件　 /　 东岸 Quest 待机首帧 × 1.65，露娜头部 90.25%、双手 90%　 /　 模型导入缩放 1.0</small></div>'
let browser=await chromium.launch({executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',headless:true})
let page=await browser.newPage({viewport:{width:1920,height:1370}})
await page.setContent(html)
await page.screenshot({path:'Kit/Scale.png'})
await browser.close()
await sharp('Kit/Scale.png').resize(960).toFile('check.png')
})()

