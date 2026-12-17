// Run after qa/check-jiangnan.ps1 -Sequence. No lab assets are required.
const fs = require('node:fs')
const path = require('node:path')
const { PNG } = require('../tools/ob/node_modules/pngjs')
const { GIFEncoder, quantize, applyPalette } = require('../tools/ob/node_modules/gifenc')
const dir = path.join(__dirname, 'local', 'town')
const gif = GIFEncoder()
for (let i = 0; i < 120; i++) {
  const name = String(i).padStart(3, '0') + '.png'
  const frame = PNG.sync.read(fs.readFileSync(path.join(dir, 'sequence', name)))
  if (frame.width !== 800 || frame.height !== 450) throw Error('Unexpected frame size in ' + name)
  const palette = quantize(frame.data, 256)
  gif.writeFrame(applyPalette(frame.data, palette), frame.width, frame.height, {palette, delay: 100, repeat: 0})
}
gif.finish()
const target = path.join(dir, 'Liujin-day.gif')
fs.writeFileSync(target, gif.bytes())
console.log('Wrote', target, gif.bytes().length, 'bytes')
