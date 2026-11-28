'use strict';

// Archive ustar déterministe : mêmes octets sur macOS et Linux.
// Aucune dépendance : l'en-tête est écrit directement selon POSIX ustar.

const fs = require('fs');
const path = require('path');

const [root, ...files] = process.argv.slice(2);
if (!root || files.length === 0) {
  console.error('usage: node scripts/tar.js ROOT FILE...');
  process.exit(2);
}

function octal(value, digits) {
  return value.toString(8).padStart(digits, '0') + '\0';
}

function header(file) {
  const stat = fs.statSync(path.join(root, file));
  if (!stat.isFile()) throw new Error('entrée non régulière : ' + file);
  if (Buffer.byteLength(file) > 100) throw new Error('nom trop long : ' + file);

  const mode = (stat.mode & 0o111) ? 0o755 : 0o644;
  const block = Buffer.alloc(512, 0);
  let offset = 0;
  const put = (text, length) => { block.write(text, offset, length, 'utf8'); offset += length; };

  put(file, 100);
  put(octal(mode, 7), 8);
  put(octal(0, 7), 8);
  put(octal(0, 7), 8);
  put(octal(stat.size, 11), 12);
  put(octal(0, 11), 12);
  block.fill(0x20, offset, offset + 8);
  offset += 8;
  put('0', 1);
  put('', 100);
  put('ustar\0', 6);
  put('00', 2);
  put('', 32);
  put('', 32);
  put(octal(0, 7), 8);
  put(octal(0, 7), 8);
  put('', 155);
  put('', 12);

  let checksum = 0;
  for (const byte of block) checksum += byte;
  block.write(checksum.toString(8).padStart(6, '0') + '\0 ', 148, 8, 'utf8');
  return block;
}

const chunks = [];
for (const file of files) {
  chunks.push(header(file));
  const data = fs.readFileSync(path.join(root, file));
  chunks.push(data);
  const padding = (512 - (data.length % 512)) % 512;
  if (padding > 0) chunks.push(Buffer.alloc(padding));
}
chunks.push(Buffer.alloc(1024));
process.stdout.write(Buffer.concat(chunks));
