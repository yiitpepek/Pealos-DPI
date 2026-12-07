#!/usr/bin/env node
/*
 * Downloads the official WinDivert 2.2.2 release in memory, verifies its
 * SHA-256, and extracts WinDivert.dll + WinDivert64.sys (+ its LGPL license)
 * directly to electron/tools/core/win32-x64 without writing unused 32-bit
 * binaries or temporary zip archives to %TEMP%.
 */
const https = require('https');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const zlib = require('zlib');

const VERSION = '2.2.2';
const URL = `https://github.com/basil00/WinDivert/releases/download/v${VERSION}/WinDivert-${VERSION}-A.zip`;
const SHA256 = '63cb41763bb4b20f600b6de04e991a9c2be73279e317d4d82f237b150c5f3f15';

const outDir = path.join(__dirname, '..', 'electron', 'tools', 'core', 'win32-x64');
const FILES = {
  [`WinDivert-${VERSION}-A/x64/WinDivert.dll`]: 'WinDivert.dll',
  [`WinDivert-${VERSION}-A/x64/WinDivert64.sys`]: 'WinDivert64.sys',
  [`WinDivert-${VERSION}-A/LICENSE`]: 'WinDivert-LICENSE.txt',
};

function downloadBuffer(url) {
  return new Promise((resolve, reject) => {
    const go = (u) => https.get(u, (res) => {
      if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location) {
        res.resume();
        return go(res.headers.location);
      }
      if (res.statusCode !== 200) return reject(new Error('HTTP ' + res.statusCode));
      const chunks = [];
      res.on('data', (c) => chunks.push(c));
      res.on('end', () => resolve(Buffer.concat(chunks)));
      res.on('error', reject);
    }).on('error', reject);
    go(url);
  });
}

function extractZipEntries(buf, wantedMap) {
  const results = {};
  // Locate End of Central Directory (EOCD) signature 0x06054b50
  let eocd = -1;
  for (let i = buf.length - 22; i >= Math.max(0, buf.length - 65557); i--) {
    if (buf.readUInt32LE(i) === 0x06054b50) { eocd = i; break; }
  }
  if (eocd < 0) throw new Error('Invalid ZIP archive (EOCD not found)');
  const cdEntries = buf.readUInt16LE(eocd + 10);
  let ptr = buf.readUInt32LE(eocd + 16);

  for (let i = 0; i < cdEntries; i++) {
    if (buf.readUInt32LE(ptr) !== 0x02014b50) throw new Error('Invalid Central Directory header');
    const method = buf.readUInt16LE(ptr + 10);
    const compSize = buf.readUInt32LE(ptr + 20);
    const nameLen = buf.readUInt16LE(ptr + 28);
    const extraLen = buf.readUInt16LE(ptr + 30);
    const commentLen = buf.readUInt16LE(ptr + 32);
    const localHdrOffset = buf.readUInt32LE(ptr + 42);
    const name = buf.slice(ptr + 46, ptr + 46 + nameLen).toString('utf8');

    if (wantedMap[name]) {
      if (buf.readUInt32LE(localHdrOffset) !== 0x04034b50) throw new Error('Invalid Local File header');
      const lNameLen = buf.readUInt16LE(localHdrOffset + 26);
      const lExtraLen = buf.readUInt16LE(localHdrOffset + 28);
      const dataStart = localHdrOffset + 30 + lNameLen + lExtraLen;
      const compData = buf.slice(dataStart, dataStart + compSize);
      const raw = method === 0 ? compData : method === 8 ? zlib.inflateRawSync(compData) : null;
      if (!raw) throw new Error(`Unsupported ZIP compression method ${method} for ${name}`);
      results[wantedMap[name]] = raw;
    }
    ptr += 46 + nameLen + extraLen + commentLen;
  }
  return results;
}

(async () => {
  console.log(`[windivert] downloading ${URL}`);
  const zipBuf = await downloadBuffer(URL);
  const got = crypto.createHash('sha256').update(zipBuf).digest('hex');
  if (got !== SHA256) {
    console.error(`[windivert] SHA-256 mismatch!\n  expected ${SHA256}\n  got      ${got}`);
    process.exit(1);
  }
  console.log('[windivert] SHA-256 verified');

  const extracted = extractZipEntries(zipBuf, FILES);
  fs.mkdirSync(outDir, { recursive: true });
  for (const [, to] of Object.entries(FILES)) {
    if (!extracted[to]) throw new Error(`Missing ${to} in WinDivert archive`);
    try {
      fs.writeFileSync(path.join(outDir, to), extracted[to]);
      console.log(`[windivert] ${to} -> ${path.relative(process.cwd(), outDir)}`);
    } catch (e) {
      console.warn(`[windivert] warning writing ${to}: ${e.message}`);
    }
  }
})().catch((e) => { console.error('[windivert]', e.message); process.exit(1); });
