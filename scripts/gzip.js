'use strict';

// gzip déterministe : blocs DEFLATE « stored », sans horodatage ni dépendance
// à la version de zlib installée sur la machine qui construit la release.

const CRC_TABLE = new Uint32Array(256);
for (let n = 0; n < 256; n++) {
  let c = n;
  for (let k = 0; k < 8; k++) c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
  CRC_TABLE[n] = c >>> 0;
}

function crc32(data) {
  let crc = 0xffffffff;
  for (const byte of data) crc = CRC_TABLE[(crc ^ byte) & 0xff] ^ (crc >>> 8);
  return (crc ^ 0xffffffff) >>> 0;
}

const chunks = [];
process.stdin.on('data', (chunk) => chunks.push(chunk));
process.stdin.on('end', () => {
  const data = Buffer.concat(chunks);
  const out = [Buffer.from([0x1f, 0x8b, 0x08, 0x00, 0, 0, 0, 0, 0, 3])];

  if (data.length === 0) {
    out.push(Buffer.from([1, 0, 0, 0xff, 0xff]));
  } else {
    let pos = 0;
    while (pos < data.length) {
      const length = Math.min(65535, data.length - pos);
      const header = Buffer.alloc(5);
      header[0] = (pos + length >= data.length) ? 1 : 0;
      header.writeUInt16LE(length, 1);
      header.writeUInt16LE((~length) & 0xffff, 3);
      out.push(header, data.subarray(pos, pos + length));
      pos += length;
    }
  }

  const tail = Buffer.alloc(8);
  tail.writeUInt32LE(crc32(data), 0);
  tail.writeUInt32LE(data.length >>> 0, 4);
  out.push(tail);
  process.stdout.write(Buffer.concat(out));
});
