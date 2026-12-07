'use client';

import { useCallback, useEffect, useRef, useState } from 'react';
import { useLanguage } from '../contexts/LanguageContext';
import {
  ActivityIcon, CheckIcon, GlobeIcon, PowerIcon, RefreshIcon, SearchIcon,
  ShieldCheckIcon, ShieldIcon, SpinnerIcon, ZapIcon,
} from './icons';
import Toast from './Toast';

function fmtSpeed(bytesPerSec) {
  if (!bytesPerSec || bytesPerSec < 1) return '0 B/s';
  if (bytesPerSec < 1024) return `${Math.round(bytesPerSec)} B/s`;
  const kb = bytesPerSec / 1024;
  if (kb < 1024) return `${kb.toFixed(1)} KB/s`;
  const mb = kb / 1024;
  return `${mb.toFixed(2)} MB/s`;
}

const SCAN_SERVICES = [
  { id: 'discord', label: 'Discord', host: 'discord.com' },
  { id: 'roblox',  label: 'Roblox',  host: 'www.roblox.com' },
  { id: 'youtube', label: 'YouTube', host: 'www.youtube.com' },
  { id: 'x',       label: 'X',       host: 'x.com' },
  { id: 'github',  label: 'GitHub',  host: 'github.com' },
];

export default function ControlPanel({ dpiStatus, onStatusChange }) {
  const { t } = useLanguage();
  const [loading, setLoading] = useState(false);
  const [toast, setToast] = useState(null);
  const [strategy, setStrategy] = useState('auto');
  const [activeProfile, setActiveProfile] = useState('smart');
  const [hud, setHud] = useState({ downSpeed: 0, upSpeed: 0, learnedCount: 0, connsActive: 0 });
  const [scanning, setScanning] = useState(false);
  const [scanResults, setScanResults] = useState({});
  const [dnsFlushed, setDnsFlushed] = useState(false);
  const prevSample = useRef(null);

  const active = !!dpiStatus.active;
  const closeToast = useCallback(() => setToast(null), []);

  useEffect(() => {
    if (typeof window === 'undefined' || !window.electron) return;
    window.electron.getAllSettings?.().then((s) => {
      if (!s) return;
      const st = s.strategy || 'auto';
      setStrategy(st);
      if (st === 'disorder') setActiveProfile('gaming');
      else if (st === 'split-disorder-tlsrec') setActiveProfile('deep');
      else if (st === 'none') setActiveProfile('dns');
      else setActiveProfile('smart');
    }).catch(() => {});
  }, []);

  useEffect(() => {
    if (typeof window === 'undefined' || !window.electron?.getNetStats) return;
    const poll = async () => {
      try {
        const s = await window.electron.getNetStats();
        const now = s?.sampledAt || Date.now();
        let downSpeed = 0;
        let upSpeed = 0;
        if (prevSample.current && now > prevSample.current.at && s.bytesDown >= prevSample.current.down) {
          const dt = (now - prevSample.current.at) / 1000;
          if (dt > 0) {
            downSpeed = (s.bytesDown - prevSample.current.down) / dt;
            upSpeed = Math.max(0, (s.bytesUp - prevSample.current.up) / dt);
          }
        }
        prevSample.current = { down: s?.bytesDown || 0, up: s?.bytesUp || 0, at: now };
        setHud({
          downSpeed,
          upSpeed,
          learnedCount: s?.learnedCount || 0,
          connsActive: s?.connsActive || 0,
        });
      } catch {}
    };
    poll();
    const id = setInterval(poll, 1500);
    return () => clearInterval(id);
  }, [active]);

  useEffect(() => {
    if (typeof window === 'undefined' || !window.electron?.onProbeResult) return;
    window.electron.onProbeResult((res) => {
      if (!res?.host) return;
      const h = String(res.host).toLowerCase();
      const match = SCAN_SERVICES.find((svc) => svc.host === h);
      if (match) {
        setScanResults((prev) => {
          const next = { ...prev, [match.id]: res };
          if (Object.values(next).every((v) => v && v.status !== 'pending')) setScanning(false);
          return next;
        });
      }
    });
  }, []);

  const act = async (fn, okKey, failKey) => {
    if (typeof window === 'undefined' || !window.electron?.[fn]) {
      setToast({ message: t('desktopOnly'), type: 'warning' });
      return;
    }
    setLoading(true);
    try {
      const r = await window.electron[fn]();
      if (r?.success) {
        onStatusChange();
        setToast({ message: t(okKey), type: 'success' });
      } else {
        setToast({ message: t(failKey), detail: r?.error, type: 'error' });
      }
    } catch (e) {
      setToast({ message: t(failKey), detail: e?.message, type: 'error' });
    } finally {
      setLoading(false);
    }
  };

  const onClick = () => (active
    ? act('stopDPI', 'protectionStopped', 'stopFailed')
    : act('startDPI', 'protectionStarted', 'startFailed'));

  const selectProfile = async (id) => {
    setActiveProfile(id);
    if (typeof window === 'undefined' || !window.electron?.setSetting) return;
    try {
      if (id === 'smart') {
        setStrategy('auto');
        await window.electron.setSetting('strategy', 'auto');
        await window.electron.setSetting('dnsProtection', true);
      } else if (id === 'gaming') {
        setStrategy('disorder');
        await window.electron.setSetting('strategy', 'disorder');
        await window.electron.setSetting('dnsProtection', true);
        window.electron.discordSet?.(true).catch(() => {});
        window.electron.appsSet?.(true).catch(() => {});
      } else if (id === 'deep') {
        setStrategy('split-disorder-tlsrec');
        await window.electron.setSetting('strategy', 'split-disorder-tlsrec');
        await window.electron.setSetting('dnsProtection', true);
      } else if (id === 'dns') {
        setStrategy('none');
        await window.electron.setSetting('strategy', 'none');
        await window.electron.setSetting('dnsProtection', true);
      }
    } catch {}
  };

  const runMultiScan = async () => {
    if (!active || scanning || typeof window === 'undefined' || !window.electron?.probeHost) return;
    setScanning(true);
    const initial = {};
    for (const svc of SCAN_SERVICES) initial[svc.id] = { status: 'pending', host: svc.host };
    setScanResults(initial);
    for (const svc of SCAN_SERVICES) {
      try { await window.electron.probeHost(svc.host); } catch {}
    }
    setTimeout(() => setScanning(false), 14000);
  };

  const handleFlushDns = async () => {
    if (typeof window === 'undefined' || !window.electron?.flushDnsCache) return;
    try {
      await window.electron.flushDnsCache();
      setDnsFlushed(true);
      setTimeout(() => setDnsFlushed(false), 2500);
    } catch {}
  };

  const ShieldGlyph = active ? ShieldCheckIcon : ShieldIcon;
  const label = loading ? (active ? t('stopping') : t('starting')) : (active ? t('stop') : t('start'));

  const PROFILES = [
    { id: 'smart',  title: t('pealosProfileSmart'),  desc: t('pealosProfileSmartDesc'),  Icon: ZapIcon },
    { id: 'gaming', title: t('pealosProfileGaming'), desc: t('pealosProfileGamingDesc'), Icon: ActivityIcon },
    { id: 'deep',   title: t('pealosProfileDeep'),   desc: t('pealosProfileDeepDesc'),   Icon: ShieldCheckIcon },
    { id: 'dns',    title: t('pealosProfileDns'),    desc: t('pealosProfileDnsDesc'),    Icon: GlobeIcon },
  ];

  return (
    <>
      {toast && <Toast message={toast.message} detail={toast.detail} type={toast.type} onClose={closeToast} />}

      <div className="flex min-h-full flex-col items-center justify-between gap-4 py-4">
        {/* Top Hero: Shield + Status + Power Button */}
        <div className="flex w-full flex-col items-center gap-4">
          <div className="relative flex shrink-0 items-center justify-center" aria-hidden>
            {active && (
              <span
                className="halo absolute rounded-full"
                style={{ width: 148, height: 148, background: 'radial-gradient(circle, var(--accent-soft) 0%, transparent 70%)' }}
              />
            )}
            <div
              className="relative flex items-center justify-center rounded-full border transition-all duration-500"
              style={{
                width: 122, height: 122,
                borderColor: active ? 'var(--accent-line)' : 'var(--line-strong)',
                background: active ? 'var(--accent-soft)' : 'var(--surface)',
              }}
            >
              <ShieldGlyph
                className="h-13 w-13 transition-colors duration-500"
                strokeWidth={1.5}
                style={{ width: 52, height: 52, color: active ? 'var(--accent)' : 'var(--text-faint)' }}
              />
            </div>
          </div>

          <div className="w-full max-w-sm text-center" aria-live="polite">
            <h2 className="text-xl font-semibold leading-tight tracking-tight wrap-anywhere"
                style={{ color: active ? 'var(--accent)' : 'var(--text)' }}>
              {active ? t('protected') : t('notProtected')}
            </h2>
            <p className="mt-1 text-[12.5px] leading-snug" style={{ color: 'var(--text-dim)' }}>
              {active ? t('dpiBypassRunning') : t('dpiBypassStopped')}
            </p>
          </div>

          <button
            type="button"
            onClick={onClick}
            disabled={loading}
            aria-busy={loading}
            data-tour="power"
            className={`btn w-full max-w-xs rounded-[var(--radius)] px-5 py-3 text-[14.5px] font-semibold ${active ? 'btn-danger' : 'btn-primary'}`}
          >
            {loading
              ? <SpinnerIcon className="spin h-[18px] w-[18px]" />
              : <PowerIcon className="h-[18px] w-[18px]" />}
            <span className="min-w-0 wrap-anywhere">{label}</span>
          </button>
        </div>

        {/* Live Telemetry HUD Strip */}
        <div className="grid w-full grid-cols-3 gap-2">
          <div className="card flex flex-col justify-between p-2.5">
            <span className="text-[11px] font-medium" style={{ color: 'var(--text-faint)' }}>{t('pealosHudStrategy')}</span>
            <span className="num mt-1 truncate text-[12.5px] font-semibold" style={{ color: active ? 'var(--accent)' : 'var(--text-dim)' }}>
              {strategy === 'auto' ? 'Auto-Race (20x)' : strategy}
            </span>
          </div>
          <div className="card flex flex-col justify-between p-2.5">
            <span className="text-[11px] font-medium" style={{ color: 'var(--text-faint)' }}>{t('pealosHudLiveSpeed')}</span>
            <span className="num mt-1 truncate text-[12.5px] font-semibold" style={{ color: 'var(--text)' }}>
              ↓ {fmtSpeed(hud.downSpeed)}
            </span>
          </div>
          <div className="card flex flex-col justify-between p-2.5">
            <span className="text-[11px] font-medium" style={{ color: 'var(--text-faint)' }}>{t('pealosHudLearned')}</span>
            <span className="num mt-1 truncate text-[12.5px] font-semibold" style={{ color: 'var(--text)' }}>
              {hud.learnedCount} ({hud.connsActive} akt.)
            </span>
          </div>
        </div>

        {/* Pealos Protection Profiles */}
        <section className="card w-full p-3">
          <div className="mb-2 flex items-center justify-between">
            <span className="text-[12px] font-semibold" style={{ color: 'var(--text-dim)' }}>{t('pealosProfileTitle')}</span>
          </div>
          <div className="grid grid-cols-2 gap-1.5">
            {PROFILES.map(({ id, title, desc, Icon }) => {
              const selected = activeProfile === id;
              return (
                <button
                  key={id}
                  type="button"
                  onClick={() => selectProfile(id)}
                  className="flex items-start gap-2 rounded-[9px] border p-2 text-start transition-colors"
                  style={{
                    borderColor: selected ? 'var(--accent-line)' : 'var(--line)',
                    background: selected ? 'var(--accent-soft)' : 'var(--bg-elev)',
                  }}
                >
                  <Icon className="mt-0.5 h-3.5 w-3.5 shrink-0" style={{ color: selected ? 'var(--accent)' : 'var(--text-faint)' }} />
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-[12px] font-semibold leading-tight" style={{ color: selected ? 'var(--accent)' : 'var(--text)' }}>
                      {title}
                    </p>
                    <p className="mt-0.5 line-clamp-2 text-[10.5px] leading-snug" style={{ color: 'var(--text-faint)' }}>
                      {desc}
                    </p>
                  </div>
                </button>
              );
            })}
          </div>
        </section>

        {/* Quick Network Tools & Multi-Platform Bypass Scanner */}
        <section className="card w-full p-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <span className="text-[12px] font-semibold" style={{ color: 'var(--text-dim)' }}>{t('pealosQuickTools')}</span>
            <div className="flex items-center gap-1.5">
              <button
                type="button"
                onClick={handleFlushDns}
                className="btn btn-ghost rounded-[7px] px-2.5 py-1 text-[11.5px] font-medium"
              >
                {dnsFlushed ? <CheckIcon className="h-3.5 w-3.5" style={{ color: 'var(--ok)' }} /> : <RefreshIcon className="h-3.5 w-3.5" />}
                <span>{dnsFlushed ? t('pealosDnsFlushed') : t('pealosFlushDns')}</span>
              </button>
              <button
                type="button"
                onClick={runMultiScan}
                disabled={!active || scanning}
                className="btn btn-ghost rounded-[7px] px-2.5 py-1 text-[11.5px] font-medium"
              >
                {scanning ? <SpinnerIcon className="spin h-3.5 w-3.5" /> : <SearchIcon className="h-3.5 w-3.5" />}
                <span>{scanning ? t('pealosScanning') : t('pealosScanAll')}</span>
              </button>
            </div>
          </div>

          {Object.keys(scanResults).length > 0 && (
            <div className="mt-2.5 flex flex-wrap gap-1.5">
              {SCAN_SERVICES.map((svc) => {
                const r = scanResults[svc.id];
                if (!r) return null;
                const pending = r.status === 'pending';
                const ok = r.ok && !r.service;
                return (
                  <div
                    key={svc.id}
                    className="flex items-center gap-1.5 rounded-[7px] border px-2 py-1 text-[11px]"
                    style={{
                      borderColor: pending ? 'var(--line)' : ok ? 'var(--accent-line)' : 'var(--line-strong)',
                      background: 'var(--bg-elev)',
                    }}
                  >
                    <span
                      className="h-2 w-2 rounded-full"
                      style={{ background: pending ? 'var(--warn)' : ok ? 'var(--ok)' : 'var(--danger)' }}
                    />
                    <span className="font-medium" style={{ color: 'var(--text)' }}>{svc.label}</span>
                    {!pending && r.technique && (
                      <span className="num text-[10px]" style={{ color: 'var(--text-faint)' }}>
                        ({r.technique})
                      </span>
                    )}
                  </div>
                );
              })}
            </div>
          )}
        </section>
      </div>
    </>
  );
}
