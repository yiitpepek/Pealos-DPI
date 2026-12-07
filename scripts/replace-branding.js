const fs = require('fs');
const path = require('path');

const rootDir = path.resolve(__dirname, '..');
const dirsToScan = ['electron', 'components', 'app', 'contexts'];

function processFile(filePath) {
  let content = fs.readFileSync(filePath, 'utf8');
  let original = content;

  // Protect github raw URLs for site-list and adblock
  const PROTECT_TOKEN_1 = '___RAW_ADBLOCK_URL___';
  const PROTECT_TOKEN_2 = '___RAW_SITES_URL___';
  content = content.replace(/\/umutxyp\/Shroudly\/site-list\/adblock\.txt/g, PROTECT_TOKEN_1);
  content = content.replace(/\/umutxyp\/Shroudly\/site-list\/sites\.json/g, PROTECT_TOKEN_2);

  // Replace case variations
  content = content.replace(/SHROUDLY/g, 'PEALOS');
  content = content.replace(/Shroudly/g, 'Pealos');
  content = content.replace(/shroudly/g, 'pealos');

  // Restore protected tokens
  content = content.replace(PROTECT_TOKEN_1, '/umutxyp/Shroudly/site-list/adblock.txt');
  content = content.replace(PROTECT_TOKEN_2, '/umutxyp/Shroudly/site-list/sites.json');

  if (content !== original) {
    fs.writeFileSync(filePath, content, 'utf8');
    console.log('Updated: ' + path.relative(rootDir, filePath).replace(/\\/g, '/'));
  }
}

function scanDir(dir) {
  const items = fs.readdirSync(dir);
  for (const item of items) {
    const full = path.join(dir, item);
    const st = fs.statSync(full);
    if (st.isDirectory()) {
      scanDir(full);
    } else if (item.endsWith('.js') || item.endsWith('.jsx') || item.endsWith('.ts') || item.endsWith('.tsx') || item.endsWith('.css') || item.endsWith('.html')) {
      processFile(full);
    }
  }
}

for (const d of dirsToScan) {
  const p = path.join(rootDir, d);
  if (fs.existsSync(p)) scanDir(p);
}

// Also process scripts/installer.nsh
const nshPath = path.join(rootDir, 'scripts', 'installer.nsh');
if (fs.existsSync(nshPath)) {
  let nsh = fs.readFileSync(nshPath, 'utf8');
  // keep legacy cleanup for Shroudly
  // but ensure Pealos is primary
  nsh = nsh.replace(/!define SHROUDLY_INET/g, '!define PEALOS_INET');
  nsh = nsh.replace(/\${SHROUDLY_INET}/g, '${PEALOS_INET}');
  nsh = nsh.replace(/shroudlyResetProxy/g, 'pealosResetProxy');
  nsh = nsh.replace(/shroudlyDiscordCleanup/g, 'pealosDiscordCleanup');
  nsh = nsh.replace(/shroudlyLoopbackCleanup/g, 'pealosLoopbackCleanup');
  nsh = nsh.replace(/shroudlyFindApp/g, 'pealosFindApp');
  nsh = nsh.replace(/shroudlyKillApp/g, 'pealosKillApp');
  nsh = nsh.replace(/shroudlyStop/g, 'pealosStop');
  nsh = nsh.replace(/shroudlyLoop/g, 'pealosLoop');
  nsh = nsh.replace(/shroudlyLinkCleanup/g, 'pealosLinkCleanup');
  nsh = nsh.replace(/shroudlyAppEnvCleanup/g, 'pealosAppEnvCleanup');
  fs.writeFileSync(nshPath, nsh, 'utf8');
  console.log('Updated: scripts/installer.nsh');
}

console.log('Branding replacement completed.');
