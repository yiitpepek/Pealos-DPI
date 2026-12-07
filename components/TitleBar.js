'use client';

import { useEffect, useState } from 'react';

/* Draggable title bar. The window buttons are the OS's own (see the
 * BrowserWindow options in electron/main.js): macOS draws its traffic lights
 * at the top left, Windows and Linux their caption buttons at the top right,
 * so we only leave room for them. Kept left-to-right in every language, like
 * the buttons themselves. */
export default function TitleBar() {
  const [platform, setPlatform] = useState(null);
  useEffect(() => { setPlatform(window.electron?.platform || 'web'); }, []);
  const mac = platform === 'darwin';

  return (
    <div
      dir="ltr"
      className={`drag flex h-[37px] shrink-0 items-center ${mac ? 'justify-center' : 'ps-3'}`}
      style={{
        // Opaque, and the very colour the OS paints behind its caption buttons
        // (Appearance sends it), so the strip reads as one piece in every
        // accent and surface. The glass gradient starts below it.
        background: 'var(--titlebar)',
        // Below the 36 px the OS's caption strip covers (titleBarOverlay in
        // electron/main.js), so the line runs on under the buttons too.
        borderBottom: '1px solid var(--line)',
        // Room for the caption buttons drawn by Windows/Linux (3 × 46 px).
        paddingRight: platform && !mac && platform !== 'web' ? 138 : undefined,
      }}
    >
      <div className="flex select-none items-center gap-2">
        <span className="text-[12.5px] font-bold tracking-wide" style={{ color: 'var(--text)' }}>
          Pealos
        </span>
        <span className="rounded-[5px] px-1.5 py-0.5 text-[10px] font-semibold tracking-wider"
              style={{ background: 'var(--accent-soft)', color: 'var(--accent)' }}>
          PRO v3.0
        </span>
      </div>
    </div>
  );
}
