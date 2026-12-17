// Run after --grass-check at 1280x720 with FIELD_REVIEW set (pngjs 7).
const { PNG } = require('pngjs')
const fs = require('node:fs')
const path = require('node:path')
const dir = process.env.FIELD_REVIEW
if (!dir) throw new Error('Set FIELD_REVIEW to the capture folder')
for (let i = 0; i < 24; ++i) {
  const [grass, bare] = [2, 3].map(phase =>
    PNG.sync.read(fs.readFileSync(path.join(dir, 'test'+i+'-'+phase+'.png'))))
  // Center of the white 3D head, clear of anti-aliased edges.
  for (let y = 32; y < 66; ++y) for (let x = 52; x < 88; ++x) {
    const k = (y * 140 + x) * 4
    const rgb = bare.data.subarray(k,k+3)
    if (Math.min(...rgb)<135 || Math.max(...rgb)-Math.min(...rgb)>3)
      throw new Error('Expected a white 3D head in sample '+i)
    for (let c = 0; c < 3; ++c) {
      if (Math.abs(grass.data[k+c] - bare.data[k+c]) > 8)
        throw new Error('Grass overlaps the head in sample '+i+' at '+x+','+y)
    }
  }
}
console.log('GRASS_COVER_OK 24 uphill samples')
