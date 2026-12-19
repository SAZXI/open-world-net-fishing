const fs = require('fs');
const dir = __dirname;
const frames = [];
let header;
for (let i = 0; i < 8; i++) {
  const b = fs.readFileSync(dir + '/stormframe' + i + '.gif');
  const tableSize = 3 * (1 << ((b[10] & 7) + 1));
  const palette = b.subarray(13, 13 + tableSize);
  if (!header) header = Buffer.from(b.subarray(0, 13));
  header[10] &= 0x70;
  let p = 13 + tableSize;
  while (b[p] === 0x21) {
    p += 2;
    while (b[p]) p += 1 + b[p];
    p++;
  }
  if (b[p] !== 0x2c) throw Error('Invalid GIF frame');
  const descriptor = Buffer.from(b.subarray(p, p + 10));
  descriptor[9] = 0x80 | (b[10] & 7);
  p += 10;
  frames.push(Buffer.from([0x21,0xf9,4,4,18,0,0,0]), descriptor, palette, b.subarray(p, b.length - 1));
}
const loop = Buffer.from([0x21,0xff,11,...Buffer.from('NETSCAPE2.0'),3,1,0,0,0]);
fs.writeFileSync(dir + '/storm-motion.gif', Buffer.concat([header, loop, ...frames, Buffer.from([0x3b])]));
