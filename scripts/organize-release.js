#!/usr/bin/env node
'use strict';

/*
 * Organizes the Windows build artifacts in dist/ into a clean, end-user
 * friendly English folder layout under release/:
 *
 *   release/
 *     Installer/      -> Pealos-<ver>-Windows-x64-Setup.exe
 *     Portable/       -> Pealos-<ver>-Windows-x64-Portable.exe
 *     One-Click Run/  -> Pealos.exe (one-click GUI launcher) + bin/ (unpacked app)
 *     README.txt      -> Short English guide for users
 */

const fs = require('fs');
const path = require('path');
const { execFileSync, spawnSync } = require('child_process');

const root = path.join(__dirname, '..');
const distDir = path.join(root, 'dist');
const releaseDir = path.join(root, 'release');
const pkg = require(path.join(root, 'package.json'));
const version = pkg.version;
const productName = (pkg.build && pkg.build.productName) || pkg.productName || 'Pealos';
const copyright = (pkg.build && pkg.build.copyright) || `Copyright © ${new Date().getFullYear()} Pealos Labs`;

const setupName = `${productName}-${version}-Windows-x64-Setup.exe`;
const portableName = `${productName}-${version}-Windows-x64-Portable.exe`;
const setupSrc = path.join(distDir, setupName);
const portableSrc = path.join(distDir, portableName);
const unpackedSrc = path.join(distDir, 'win-unpacked');
const launcherSrc = path.join(__dirname, 'oneclick-launcher.c');
const icoPath = path.join(root, 'public', 'icon.ico');

function zigCommand() {
  if (spawnSync('zig', ['version'], { stdio: 'ignore' }).status === 0) return ['zig'];
  const py = process.platform === 'win32' ? 'python' : 'python3';
  if (spawnSync(py, ['-m', 'ziglang', 'version'], { stdio: 'ignore' }).status === 0) return [py, '-m', 'ziglang'];
  return null;
}

function compileLauncher(outExe) {
  const zig = zigCommand();
  if (zig) {
    execFileSync(
      zig[0],
      [...zig.slice(1), 'cc', '-target', 'x86_64-windows-gnu', '-Wl,--subsystem,windows', '-O2', '-s', '-o', outExe, launcherSrc],
      { stdio: 'inherit' }
    );
    return true;
  }
  try {
    execFileSync('clang', ['-Wl,--subsystem,windows', '-O2', '-o', outExe, launcherSrc], { stdio: 'inherit' });
    return true;
  } catch {}
  try {
    execFileSync('cl', ['/nologo', '/O2', launcherSrc, 'user32.lib', `/Fe:${outExe}`, '/link', '/SUBSYSTEM:WINDOWS'], { stdio: 'inherit' });
    return true;
  } catch {}
  return false;
}

async function stampLauncherResources(exePath) {
  const { NtExecutable, NtExecutableResource, Data, Resource } = await import('resedit');
  const exe = NtExecutable.from(fs.readFileSync(exePath), { ignoreCert: true });
  const res = NtExecutableResource.from(exe);

  if (fs.existsSync(icoPath)) {
    const icons = Data.IconFile.from(fs.readFileSync(icoPath)).icons.map((i) => i.data);
    Resource.IconGroupEntry.replaceIconsForResource(res.entries, 1, 1033, icons);
  }

  const [major, minor, patch] = String(version).split(/[.-]/).map((n) => parseInt(n, 10) || 0);
  const v = Resource.VersionInfo.createEmpty();
  v.setFileVersion(major, minor, patch, 0, 1033);
  v.setProductVersion(major, minor, patch, 0, 1033);
  v.setStringValues(
    { lang: 1033, codepage: 1200 },
    {
      CompanyName: (pkg.author && pkg.author.name) || 'Pealos Labs',
      FileDescription: productName,
      ProductName: productName,
      InternalName: productName,
      OriginalFilename: `${productName}.exe`,
      LegalCopyright: copyright,
      FileVersion: version,
      ProductVersion: version,
    }
  );
  v.outputToResourceEntries(res.entries);

  res.outputResource(exe);
  fs.writeFileSync(exePath, Buffer.from(exe.generate()));
}

async function main() {
  if (!fs.existsSync(unpackedSrc)) {
    throw new Error(`Missing unpacked directory: ${unpackedSrc}`);
  }
  if (!fs.existsSync(setupSrc)) {
    throw new Error(`Missing installer: ${setupSrc}`);
  }
  if (!fs.existsSync(portableSrc)) {
    throw new Error(`Missing portable executable: ${portableSrc}`);
  }

  fs.rmSync(releaseDir, { recursive: true, force: true, maxRetries: 5, retryDelay: 300 });
  const installerDir = path.join(releaseDir, 'Installer');
  const portableDir = path.join(releaseDir, 'Portable');
  const oneClickDir = path.join(releaseDir, 'One-Click Run');
  const binDir = path.join(oneClickDir, 'bin');

  fs.mkdirSync(installerDir, { recursive: true });
  fs.mkdirSync(portableDir, { recursive: true });
  fs.mkdirSync(oneClickDir, { recursive: true });

  // 1. Installer
  fs.copyFileSync(setupSrc, path.join(installerDir, setupName));
  console.log(`[release] Installer -> ${path.join('release', 'Installer', setupName)}`);

  // 2. Portable (single file, no install)
  fs.copyFileSync(portableSrc, path.join(portableDir, portableName));
  console.log(`[release] Portable  -> ${path.join('release', 'Portable', portableName)}`);

  // 3. One-Click Run (clean launcher + bin/)
  fs.cpSync(unpackedSrc, binDir, { recursive: true });
  const launcherOut = path.join(oneClickDir, `${productName}.exe`);
  if (compileLauncher(launcherOut)) {
    await stampLauncherResources(launcherOut);
    console.log(`[release] One-Click -> ${path.join('release', 'One-Click Run', `${productName}.exe`)}`);
  } else {
    const cmdOut = path.join(oneClickDir, `Start ${productName}.cmd`);
    fs.writeFileSync(cmdOut, `@echo off\r\nstart "" "%~dp0bin\\${productName}.exe" %*\r\n`, 'utf8');
    console.log(`[release] One-Click -> ${path.join('release', 'One-Click Run', `Start ${productName}.cmd`)}`);
  }

  // 4. User guide
  const readme = [
    `${productName} v${version} - Choose how you want to run:`,
    '',
    '1. Installer',
    `   Open the "Installer" folder and double-click "${setupName}".`,
    '   Installs Pealos on your PC with Desktop & Start Menu shortcuts and automatic updates.',
    '',
    '2. Portable (No Install)',
    `   Open the "Portable" folder and double-click "${portableName}".`,
    '   Single standalone file — no installation needed. Copy it anywhere (USB, Desktop, etc.).',
    '',
    '3. One-Click Run (Instant Launch)',
    `   Open the "One-Click Run" folder and double-click "${productName}.exe".`,
    '   Starts immediately with zero installation and zero extraction delay.',
    '   (Keep the "bin" folder next to Pealos.exe.)',
    '',
  ].join('\r\n');
  fs.writeFileSync(path.join(releaseDir, 'README.txt'), readme, 'utf8');
  console.log(`[release] Ready in ${releaseDir}`);
}

main().catch((err) => {
  console.error(`[release] ERROR: ${err.message}`);
  process.exit(1);
});
