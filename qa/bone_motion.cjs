// All angles are authored in the unflipped, Y-down drawing. The root handles reflection.
// [upper arm, forearm, prop] in degrees. Positive Y points down, left is 180.
const rad = Math.PI/180
const bone = (angle,length) => [Math.round(length*Math.cos(angle*rad)),Math.round(length*Math.sin(angle*rad))]
const add = (a,b) => a.map((v,i)=>v+b[i])
const sub = (a,b) => a.map((v,i)=>v-b[i])

// Four exposures for the opening cut and the return, five for the last cut.
// Side views keep the elbow below the hand during the lift, then open on the downstroke.
const side = {
  slash:  [[132,206,233],[158,191,187],[116,142,126],[99,139,155]],
  return: [[105,136,115],[154,184,170],[152,220,234],[116,177,193]],
  finish: [[132,195,215],[155,222,239],[160,188,181],[109,130,117],[93,143,157]],
  cast:   [[99,156,182],[119,179,215],[144,210,242],[155,226,253],
           [156,220,240],[162,188,180],[138,172,172],[107,146,164]]
}
// Facing south, the character's left is screen right. Gather low on the
// first beat, lift to screen right, then sweep through to screen left.
const front = {
  slash:  [[93,39,78],[61,-10,18],[103,73,91],[142,157,162]],
  return: [[105,54,84],[72,-12,26],[107,83,98],[138,166,170]],
  finish: [[106,53,86],[54,-17,10],[82,34,59],[116,110,127],[153,172,179]],
  cast:   [[113,123,179],[132,158,204],[152,186,231],[160,215,249],
           [143,150,168],[125,83,90],[113,74,107],[103,79,139]]
}
const back = {
  slash:  [[66,6,-12],[8,-51,-65],[-36,-94,-108],[31,-15,-40]],
  return: [[-32,-95,-112],[-30,-86,-79],[13,-44,-21],[44,7,12]],
  finish: [[57,16,6],[17,-41,-33],[-32,-87,-103],[-23,-66,-85],[46,5,-21]],
  cast:   [[51,13,7],[24,-20,-20],[13,-42,-52],[12,-55,-71],
           [0,-75,-76],[-36,-99,-90],[-16,-55,-60],[44,-4,-13]]
}
function angles(view,d,i,out,action,k) {
  const profile = d>0 && d<4
  const offset = [0,-24,0,24,0][d]
  const table = d===0 ? front : d===4 ? back : side
  if(!i && table[action]) {
    const [upper,fore,rot]=table[action][k]
    const follow={
      cast:[0,0,0,0,.54,1,.58,.2],slash:[0,1,.55,.2],
      return:[.4,1,0,.25],finish:[0,0,1,.48,.2]
    }[action][k]
    let a=upper+offset*follow, b=fore+offset*follow, tool=rot+offset*follow
    if(action==='cast' && k===5) tool=90+d*45
    // Keep the lifted prop clear of the eyes in the near diagonal.
    if(view===1 && tool>201) tool=201+(tool-201)*.28
    if(view===5 && tool>195 && !(action==='cast' && k===5)) tool=195+(tool-195)*.38
    if(view===7 && tool>210) tool=210+(tool-210)*.74
    // In profile the far wrist must clear the leading edge of the tunic.
    if(view===6 && a<126) { a=126; b=Math.max(158,b) }
    return [a,b,tool]
  }
  if(i && (action==='hold'||action==='guard')) {
    // NE: leave the shield rim visible beyond the far shoulder.
    if(view===3) return action==='hold'?[90,177,0]:[52,205,-8]
    if(view===6 && action==='guard') return [64,166,0]
    if(action==='guard') return [[72,123,0],[94,169,0],[83,164,0],[149,209,0],[242,311,0]][d]
    return [[71,116,0],[93,149,0],[102,184,0],[159,203,0],[254,304,0]][d]
  }
  if(i && action==='brace'){
    const rest=angles(view,d,i,out,'hold',0)
    const block=[
      [124,196,8],[115,204,-8],[125,205,-9],[52,205,-8],
      [215,259,-7],[138,218,-7],[117,205,-9],[124,203,-7]
    ][view]
    const t=[0,.38,.8,1,1,.84,.45,0][k]
    return rest.map((a,n)=>a+(block[n]-a)*t)
  }
  const rest=[135,155,165,193,18][d]
  if(action==='jump'){
    const lift=[0,14,35,47,40,23,6,0][k]
    if(profile) {
      const base=view===6&&!i?126:88
      return [base+lift*(i?-.65:1),base+45+lift*(i?-.45:1),rest+lift*.45]
    }
    return [90-out*(10+lift),90+out*(10-lift),rest+lift*.16]
  }
  if(action==='run'){
    const t=(k+(i?4:0))%8
    const drive=[-1,-.6,.12,.78,1,.6,-.12,-.78][t]
    if(profile){
      const base=view===6&&!i?109:83
      return [base+drive*26,base+62+drive*19,rest+drive*10]
    }
    return [90-out*(15+drive*6),90+out*(25+drive*22),rest+drive*7]
  }
  const swing=action==='walk'?Math.sin(k*Math.PI/4)*18*(i?-1:1):0
  if(profile) {
    if(view===6 && !i) return [126+swing*.18,161+swing*.25,rest+swing*.35]
    const lift=i ? 0 : d===2?9:5
    return [81+lift+swing,116+lift+swing,rest+swing*.35]
  }
  // Keep the elbow just outside the seam, relaxed wrists close to the side.
  return [90-10*out+swing*.32,90+10*out+swing*.45,rest+swing*.45]
}

// Pixel-authored bow lanes. Each row gives the bow centre relative to shoulder height,
// the holding elbow, then successive [distance in lattice steps, drawing elbow] keys.
// The nock is solved ON the lane, never by drawing a line from a free hand to a moving tip.
const lanes = [
  [[0,8],[-3,5], [[4,3,5],[6,4,5],[8,4,4],[10,5,3]]],
  [[-10,10],[0,6], [[6,-5,3],[7,-5,4],[9,-4,5],[11,-4,4]]],
  [[-15,0],[-6,2], [[4,-5,3],[6,-4,4],[8,-3,5],[10,-3,5]]],
  [[-13,-2],[-6,0], [[3,3,5],[4,4,5],[5,4,4],[7,5,2]]],
  [[0,-8],[5,-3], [[4,-3,-5],[6,-4,-5],[8,-4,-4],[10,-5,-3]]],
  [[-10,-10],[0,-6], [[6,-6,-1],[7,-6,1],[9,-5,3],[11,-3,5]]],
  [[-14,0],[-5,2], [[4,-5,-2],[6,-5,-4],[8,-4,-5],[9,-4,-5]]],
  [[-11,5],[-5,4], [[3,6,1],[4,5,-3],[6,1,-6],[8,2,-6]]]
]
// Lower both grips together at rest and on recovery. Per-view integer
// elbow positions keep the two rigid arm segments within rounding error.
const ready = [
  [1,[3,5],[-4,5]], [1,[-5,3],[-1,6]], [0,[-5,3],[-6,2]], [1,[3,5],[-5,2]],
  [0,[-3,-5],[5,-2]], [0,[-6,-1],[2,-6]], [1,[-5,-2],[-4,4]], [1,[6,1],[-4,5]]
]
// Intermediate rise, then a short release follow-through on the free hand.
const rise = [
  [0,[3,5],[-4,5]], [0,[-5,4],[0,6]], [0,[-4,4],[-6,2]], [1,[4,5],[-6,2]],
  [0,[-4,-5],[5,-3]], [0,[-6,1],[1,-6]], [1,[-5,-4],[-5,3]], [1,[5,-3],[-4,5]]
]
const recoil = [
  [5,2,0,-1],[-4,4,2,-1],[-3,5,1,0],[5,2,1,1],
  [-5,-2,0,1],[-2,6,1,1],[-4,-5,1,0],[2,-6,1,-1]
]
function solve(view,d,i,shoulder,action,k) {
  const split=action==='draw'||action==='aim'
  if(split) {
    const [center,hold,keys]=lanes[view]
    const [length,x,y]=keys[[0,1,2,3,3,3,2,0][k]]
    const [dx,dy]=[[0,1],[-1,1],[-1,0],[-1,-1],[0,-1]][d]
    const low=k===0||k===7
    const stage=low?ready[view]:k===1?rise[view]:null
    const origin=stage?add(center,[stage[0],low?2:1]):center
    const target=i?origin:sub(origin,[dx*length,dy*length])
    const h=sub(target,[shoulder[0],shoulder[1]+28])
    if(!i && k===5){
      const [a,b,u,v]=recoil[view]
      return {j:[a,b],h:add(h,[u,v]),rot:0}
    }
    return {j:stage?stage[1+i]:i?hold:[x,y],h,rot:i?90+45*d:0}
  }
  const [upper,fore,rot]=angles(view,d,i,Math.sign(shoulder[0]),action,k)
  const j=bone(upper,6)
  return {j,h:add(j,bone(fore,5.5)),rot}
}
module.exports={solve}
