// Tiny dependency-free .xlsx reader (shared strings + first sheet). Uses PowerShell/tar-free unzip via Node's zlib on the zip central directory.
import fs from 'node:fs';
import zlib from 'node:zlib';

function unzip(buf) {
  const files = {};
  let eocd = buf.lastIndexOf(Buffer.from([0x50, 0x4b, 0x05, 0x06]));
  const count = buf.readUInt16LE(eocd + 10);
  let p = buf.readUInt32LE(eocd + 16);
  for (let i = 0; i < count; i++) {
    const method = buf.readUInt16LE(p + 10), csize = buf.readUInt32LE(p + 20);
    const nlen = buf.readUInt16LE(p + 28), elen = buf.readUInt16LE(p + 30), clen = buf.readUInt16LE(p + 32);
    const local = buf.readUInt32LE(p + 42);
    const name = buf.toString('utf8', p + 46, p + 46 + nlen);
    const lnlen = buf.readUInt16LE(local + 26), lelen = buf.readUInt16LE(local + 28);
    const data = buf.subarray(local + 30 + lnlen + lelen, local + 30 + lnlen + lelen + csize);
    files[name] = method === 8 ? zlib.inflateRawSync(data) : data;
    p += 46 + nlen + elen + clen;
  }
  return files;
}
const dec = s => s.replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'");

export function readSheet(path, sheet = 'xl/worksheets/sheet1.xml') {
  const f = unzip(fs.readFileSync(path));
  const ssx = f['xl/sharedStrings.xml']?.toString('utf8') || '';
  const ss = [...ssx.matchAll(/<si>([\s\S]*?)<\/si>/g)].map(m => [...m[1].matchAll(/<t[^>]*>([\s\S]*?)<\/t>/g)].map(x => dec(x[1])).join(''));
  const x = f[sheet].toString('utf8');
  return [...x.matchAll(/<row[^>]*>([\s\S]*?)<\/row>/g)].map(r => {
    const row = {};
    for (const c of r[1].matchAll(/<c r="([A-Z]+)\d+"([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g)) {
      const v = (c[3] || '').match(/<v>([\s\S]*?)<\/v>/) || (c[3] || '').match(/<t[^>]*>([\s\S]*?)<\/t>/);
      row[c[1]] = v ? (/t="s"/.test(c[2]) ? ss[+v[1]] : dec(v[1])) : '';
    }
    return row;
  });
}
