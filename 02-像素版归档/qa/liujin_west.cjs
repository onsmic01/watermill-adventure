// Run after qa/liujin_trip_check.gd -- --capture --sequence. No lab assets are required.
const fs = require('node:fs')
const path = require('node:path')
const { PNG } = require('../tools/ob/node_modules/pngjs')
const { GIFEncoder, quantize, applyPalette } = require('../tools/ob/node_modules/gifenc')
const dir = path.join(__dirname, 'local', 'road')
const gif = GIFEncoder()
for (let i = 0; i < 64; i++) {
  const name = 'west-' + String(i).padStart(3, '0') + '.png'
  const frame = PNG.sync.read(fs.readFileSync(path.join(dir, name)))
  if (frame.width !== 720 || frame.height !== 405) throw Error('Unexpected frame size in ' + name)
  const palette = quantize(frame.data, 256)
  gif.writeFrame(applyPalette(frame.data, palette), frame.width, frame.height, {palette, delay: i === 63 ? 1250 : 50, repeat: 0})
}
gif.finish()
const target = path.join(dir, 'west.gif')
fs.writeFileSync(target, gif.bytes())
console.log('Wrote', target, gif.bytes().length, 'bytes')
