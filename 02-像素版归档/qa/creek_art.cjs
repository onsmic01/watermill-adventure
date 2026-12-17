// Original 64px game icons. Each stamp is drawn at design size, facing right.
// node qa/creek_art.cjs --write   (default mode verifies existing PNG and SVG)
const fs = require('node:fs')
const path = require('node:path')
const { PNG } = require('../tools/ob/node_modules/pngjs')
const folder = path.resolve(__dirname,'../art/creek')
const write = process.argv.includes('--write')
if(write) fs.mkdirSync(folder,{recursive:true})
const inks = {
  x:'211d36', n:'2b3453', b:'36517b', d:'216479', t:'179495',
  a:'47cebb', m:'a0f5d9', w:'fff9d9', i:'dcfbff', s:'85cdf0',
  g:'965035', o:'d78638', y:'ffc565', l:'fff1ac',
  r:'902f50', f:'eb6057', p:'ffb076'
}
const names = {sword:'涟光',bow:'翠羽',wand:'望潮',shield:'水轮'}
const points = {sword:[[29,0]],bow:[[-4,-18],[-4,18]],wand:[[21,0]],shield:[[0,0]]}

function design(id){
  const grid=Array.from({length:64},()=>Array(64).fill('.'))
  function dot(x,y,c){
    if(!inks[c] || x < -31 || x > 30 || y < -31 || y > 30) throw Error(id+' pixel '+[x,y,c])
    grid[y+32][x+32]=c
  }
  function stamp(x,y,rows,sy=1){
    rows.forEach((row,j)=>[...row].forEach((c,i)=>{if(c!=='.') dot(x+i,y+j*sy,c)}))
  }
  if(id==='sword'){
    // A narrow white crest over two bands of river colour.
    stamp(4,-3,[
      '..nnnnnnnnnnnnnnnnn',
      '.biwwwwwwwwwwwwwwwwissn',
      'bmaaaammiiisssssssiiiiiib',
      'dtddtaiiiimmmiiiiiisssiiiw',
      'btttmmssaaaaattttttttadbn',
      '.bddddtttttdddddddddbn',
      '..nnnnnnnnnnnnnnnn'
    ])
    stamp(-7,-2,[
      '.nnn.....nn',
      'nlyyngogoyg',
      'ymaonygygyo',
      'nodgngogogg',
      '.xxx.xxxxxn'
    ])
    stamp(1,-6,[
      '......nn',
      '....nnyo',
      '...nlya.',
      '..nyoan.',
      '.ngymdyn',
      '.nyamabyn',
      '.olawmtgon',
      '.ngtytdyn',
      '.nggonyn',
      '..nognn',
      '...noon',
      '....nnog',
      '......nn'
    ])
    stamp(-5,2,['.xrrx','rfpffrx','.xrrfpfr','...xxrrx'])
  }else if(id==='bow'){
    for(const sy of [-1,1]){
      stamp(-6,0,[
        '.....xyox',
        '.....xogx',
        '.....nyon',
        '.....nlgon',
        '......nydtn',
        '......nlamdn',
        '......nywatn',
        '......nogatn',
        '......nyntan',
        '.....nlydtan',
        '....nlyodamn',
        '...nlyndtan',
        '..nyondtmn',
        '.nlonamnn',
        '.nydan',
        '.ngon',
        '.nlyn',
        'nmatn',
        'nwmn',
        '.nn'
      ],sy)
    }
    stamp(-1,-2,['yln','gox','yyn','ogn','yln'])
    for(const sy of [-1,1]) stamp(4,6*sy,['..nn','.ntn','namn','nnn'],sy)
  }else if(id==='wand'){
    stamp(-7,-2,[
      '..nnn....nn......nn.....nn',
      '.nylnoognylooooogyloooonyy',
      'nyaagogygoytaattdaydatatol',
      '.nognggnggobddddngobdddnog',
      '..nnn....nn......nn.....nn'
    ])
    stamp(13,-7,[
      '.......nnnn',
      '.....nnlllyon',
      '....nlyooonn',
      '...nlyon..nn',
      '..nlygn.nnamn',
      '.nyygn.nawmtn',
      '.nltan.nmmadn',
      'nylamynatdan',
      '.noyan.ndtdn',
      '.noygn..nnn',
      '..nyyon...nn',
      '...noyynnnlyn',
      '....ngoyyyon',
      '.....nnoggn',
      '.......nnn'
    ])
    stamp(24,-2,['...n','..nln','.nlyon','..non','...n'])
    stamp(11,1,['.xrrx','.nfpfx','nfrxrx','rrx.nfr','rx..nfr','....nr'])
  }else if(id==='shield'){
    const widths=[6,8,9,9,9,9,9,9,9,9,9,9,9,8,8,7,6,5,4,3,2,1]
    for(const [i,w] of widths.entries())for(let x=-w;x<=w;x++){
      const y=i-10
      const edge=Math.min(w-Math.abs(x),i)
      const ring=edge===0?'x':edge===1?(x<0||i<2?'l':'o'):edge===2?(x<0?'o':'g'):null
      dot(x,y,ring||(x<0?y<0?'t':'d':y<0?'d':'b'))
    }
    stamp(-6,-7,[
      '.....nyl.....',
      '....nylyn....',
      '...nnyoynn...',
      '..nymnnnmyn..',
      '.nymndyndmyn.',
      '.nmndnyndnmn.',
      'nyndnylyndnyn',
      'nlyyylwlyyyln',
      'nondnylyndnon',
      '.ntndnyndntn.',
      '.naynoyonyan.',
      '..notnnnton..',
      '...nnatann...',
      '.....nan.....',
      '......m......'
    ])
    for(const s of [-1,1]){
      dot(7*s,-7,'w')
      dot(7*s,2,'y')
      dot(4*s,6,'l')
    }
    stamp(-1,-10,['nyo','nyo','nln'])
  }
  return grid
}

function verify(grid,id) {
  const seen = new Set()
  const stack = [[32,32]]
  while(stack.length){
    const [x,y]=stack.pop(),k=x+y*64
    if(grid[y][x]==='.' || seen.has(k)) continue
    seen.add(k)
    for(let dy=-1;dy<=1;dy++) for(let dx=-1;dx<=1;dx++)stack.push([x+dx,y+dy])
  }
  if(seen.size!==grid.flat().filter(c=>c!=='.').length || !seen.size) throw Error(id+' disconnected')
  for(const [x,y] of points[id]) if(grid[32+y][32+x]==='.') throw Error(id+' empty landmark')
  console.log(id,seen.size,'pixels')
}

function save(name,data){
  const file=path.join(folder,name)
  if(write) return fs.writeFileSync(file,data)
  if(typeof data==='string' ? fs.readFileSync(file,'utf8').replaceAll('\r\n','\n')!==data :
    !fs.readFileSync(file).equals(data)) throw Error(name+' differs from source')
}

for(const [id,label] of Object.entries(names)){
  const grid=design(id)
  verify(grid,id)
  const name=id+'_creek'+id+'_right'
  const png=new PNG({width:64,height:64})
  png.data.fill(0)
  const paths={}
  grid.forEach((row,y)=>{
    for(let x=0;x<64;x++){
      const c=row[x]
      if(c==='.') continue
      png.data.writeUInt32BE(parseInt(inks[c]+'ff',16),4*(64*y+x))
      if(c===row[x-1]) continue
      let end=x+1
      while(row[end]===c)end++
      paths[c]=(paths[c]||'')+'M'+x+' '+y+'h'+(end-x)+'v1H'+x+'Z'
    }
  })
  const svg=['<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64" shape-rendering="crispEdges">',
    '  <title>水车村 · '+label+'</title>',...Object.entries(paths).map(([c,d])=>'  <path fill="#'+inks[c]+'" d="'+d+'"/>'),'</svg>','']
  save(name+'.png',PNG.sync.write(png))
  save(name+'.svg',svg.join('\n'))
}
console.log('CREEK_ART true')
