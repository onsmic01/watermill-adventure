const sharp=require('sharp'),fs=require('fs');
const pixels=fs.readFileSync('capture.rgb');
if(pixels.length!==800*450*3*180)throw Error('capture incomplete');
sharp(pixels,{raw:{width:800,height:450*180,channels:3,pageHeight:450}}).webp({quality:79,effort:2,loop:0,delay:50}).toFile('weather.webp').then(async()=>console.log((await sharp('weather.webp',{animated:true}).metadata()).pages))
