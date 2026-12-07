const fs = require('fs');
const path = require('path');

const rootDir = path.resolve(__dirname, '..');
const targetDirs = ['app', 'components', 'contexts', 'electron', 'locales', 'public', 'core', 'scripts'];
const targetFiles = ['package.json', 'README.md', 'SECURITY.md'];
const ignoreFiles = new Set(['scripts/find-shroudly.js', 'scripts/replace-branding.js']);

function checkFile(full, results) {
  const rel = path.relative(rootDir, full).replace(/\\/g, '/');
  if (ignoreFiles.has(rel)) return;
  if (!['.js', '.jsx', '.ts', '.tsx', '.json', '.html', '.css', '.md', '.c', '.h', '.nsh', '.sh'].includes(path.extname(full)) && path.basename(full) !== 'Makefile') return;
  const content = fs.readFileSync(full, 'utf8');
  if (/shroudly/i.test(content)) {
    const lines = content.split('\n');
    lines.forEach((line, idx) => {
      if (/shroudly/i.test(line) && !/\/umutxyp\/Shroudly\/site-list\//.test(line)) {
        results.push({
          file: rel,
          line: idx + 1,
          text: line.trim()
        });
      }
    });
  }
}

function searchDir(dir, results = []) {
  if (!fs.existsSync(dir)) return results;
  const items = fs.readdirSync(dir);
  for (const item of items) {
    if (['node_modules', '.git', '.next', 'out', 'dist', 'release', 'bin'].includes(item)) continue;
    const full = path.join(dir, item);
    const stat = fs.statSync(full);
    if (stat.isDirectory()) {
      searchDir(full, results);
    } else {
      checkFile(full, results);
    }
  }
  return results;
}

let allMatches = [];
for (const f of targetFiles) {
  const full = path.join(rootDir, f);
  if (fs.existsSync(full)) checkFile(full, allMatches);
}
for (const d of targetDirs) {
  allMatches = allMatches.concat(searchDir(path.join(rootDir, d)));
}

console.log(`Found ${allMatches.length} occurrences in ${targetDirs.join(', ')}:`);
allMatches.forEach(m => {
  console.log(`${m.file}:${m.line} ${m.text}`);
});
