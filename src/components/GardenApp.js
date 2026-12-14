import React, { useState, useRef, useEffect } from 'react';
import './GardenApp.css';

const PHASE = { SETUP: 'setup', GROWING: 'growing', COMPLETE: 'complete', DEAD: 'dead' };

// Returns the UTC timestamp for midnight of the current day in NYC time
const nycMidnightMs = () => {
  const now = new Date();
  const dateStr = now.toLocaleDateString('en-CA', { timeZone: 'America/New_York' }); // "YYYY-MM-DD"
  const utcProxy = new Date(now.toLocaleString('en-US', { timeZone: 'UTC' }));
  const nycProxy = new Date(now.toLocaleString('en-US', { timeZone: 'America/New_York' }));
  return new Date(dateStr + 'T00:00:00Z').getTime() + (utcProxy - nycProxy);
};

const TIME_FILTERS = [
  { key: '7d',   label: 'Week',     ms: 7   * 86400000 },
  { key: '14d',  label: '2 Weeks',  ms: 14  * 86400000 },
  { key: '30d',  label: 'Month',    ms: 30  * 86400000 },
  { key: '180d', label: '6 Months', ms: 180 * 86400000 },
  { key: '365d', label: 'Year',     ms: 365 * 86400000 },
  { key: 'all',  label: 'All Time', ms: null },
];

// ── Isometric grid ─────────────────────────────────────────────────────────────
const DX = 40, DY = 20;
// N apex is always fixed so the forest feels anchored at the top-center
const GRID_OX = 310, GRID_OY = 100;

const sr = (seed, mod) => ((seed * 1664525 + 1013904223) >>> 0) % mod;

// Compute platform corners + fill positions for `count` trees.
// Both COLS and ROWS grow together (≈√count) so the diamond expands in all
// four isometric directions equally — not just downward.
function buildForestLayout(count) {
  const SIDE = Math.max(5, Math.ceil(Math.sqrt(count + 1)));
  const COLS = SIDE, ROWS = SIDE;
  const OX = GRID_OX, OY = GRID_OY;

  const isoPos = (col, row) => ({
    x: OX + (col - row) * DX,
    y: OY + (col + row + 1) * DY,
  });

  // Platform diamond corners — symmetric when COLS === ROWS
  const N = { x: OX,                      y: OY };
  const E = { x: OX + COLS * DX,          y: OY + COLS * DY };
  const S = { x: OX,                      y: OY + (COLS + ROWS) * DY }; // COLS-ROWS=0
  const W = { x: OX - ROWS * DX,          y: OY + ROWS * DY };

  // Fill from grid center outward so early trees land in the prime center spots
  const allPos = [];
  for (let r = 0; r < ROWS; r++)
    for (let c = 0; c < COLS; c++)
      allPos.push([c, r]);
  const cC = (COLS - 1) / 2, rC = (ROWS - 1) / 2;
  allPos.sort((a, b) => {
    const da = (a[0] - cC) ** 2 + (a[1] - rC) ** 2;
    const db = (b[0] - cC) ** 2 + (b[1] - rC) ** 2;
    return da - db;
  });

  // ViewBox: 100 px padding each side, platform always centered at x=310
  const PAD = 100;
  const vbX = W.x - PAD;
  const vbW = (E.x - W.x) + 2 * PAD;
  const vbH = S.y + 80;

  return { COLS, ROWS, isoPos, N, E, S, W, positions: allPos, vbX, vbW, vbH };
}

// ── Platform ──────────────────────────────────────────────────────────────────
function Platform({ N, E, S, W }) {
  const D = 40; // dirt wall depth
  const pt = (pts) => pts.map(([x, y]) => `${x},${y}`).join(' ');
  return (
    <g>
      {/* Left dirt wall */}
      <polygon points={pt([[W.x,W.y],[S.x,S.y],[S.x,S.y+D],[W.x,W.y+D]])} fill="#a07828" />
      <polygon points={pt([[W.x,W.y],[S.x,S.y],[S.x,S.y+D-10],[W.x,W.y+D-10]])} fill="#c09040" />
      <polygon points={pt([[W.x,W.y],[S.x,S.y],[S.x,S.y+D-20],[W.x,W.y+D-20]])} fill="#d8a852" />
      {/* Right dirt wall */}
      <polygon points={pt([[S.x,S.y],[E.x,E.y],[E.x,E.y+D],[S.x,S.y+D]])} fill="#785018" />
      <polygon points={pt([[S.x,S.y],[E.x,E.y],[E.x,E.y+D-10],[S.x,S.y+D-10]])} fill="#8c6028" />
      {/* Grass top face */}
      <polygon points={pt([[N.x,N.y],[E.x,E.y],[S.x,S.y],[W.x,W.y]])} fill="#5ec244" />
      {/* Highlight edges */}
      <polyline points={pt([[N.x,N.y],[E.x,E.y]])} fill="none" stroke="#78d858" strokeWidth="3.5" opacity="0.7" />
      <polyline points={pt([[N.x,N.y],[W.x,W.y]])} fill="none" stroke="#78d858" strokeWidth="3.5" opacity="0.7" />
      {/* Inner lighter patch (quarter-diamond highlight) */}
      <polygon points={pt([[N.x,N.y],[(N.x+E.x)/2,(N.y+E.y)/2],[(N.x+S.x)/2,(N.y+S.y)/2],[(N.x+W.x)/2,(N.y+W.y)/2]])} fill="#6ed04a" opacity="0.25" />
      {/* Shadow edges */}
      <polyline points={pt([[W.x,W.y],[S.x,S.y]])} fill="none" stroke="#44a02c" strokeWidth="1.5" opacity="0.4" />
      <polyline points={pt([[S.x,S.y],[E.x,E.y]])} fill="none" stroke="#44a02c" strokeWidth="1.5" opacity="0.4" />
    </g>
  );
}

// ── OakTree — scales from sapling to full oak based on minutes ────────────────
// `sizeMinutes` lets callers fix the geometry and scale it with CSS instead,
// so size changes can animate smoothly.
function OakTree({ x, y, minutes, seed, sizeMinutes }) {
  const sc = 0.6 + Math.min(sizeMinutes ?? minutes, 60) / 60 * 0.8; // 0.6 (sapling) → 1.4 (full grown)
  const R  = 18 * sc;
  const TH = 10 * sc;
  const TW = 5.5 * sc;
  const [c1, c2, c3] = minutes >= 40
    ? ['#173d1a', '#215224', '#2d6a30']
    : minutes >= 15
    ? ['#1e5220', '#2a6e2c', '#388838']
    : ['#257228', '#348234', '#44a044'];
  return (
    <g transform={`translate(${x},${y})`}>
      <ellipse cx={R*0.35} cy={R*0.22} rx={R*0.88} ry={R*0.34} fill="rgba(0,0,0,0.22)" />
      <rect x={-TW/2} y={-TH} width={TW} height={TH+1} rx={TW*0.35} fill="#6b4220" />
      <rect x={-TW*0.12} y={-TH} width={TW*0.28} height={TH} rx={TW*0.12} fill="#8a5c30" opacity="0.5" />
      {/* Crown — overlapping circles forming irregular wide oak canopy */}
      <circle cx={ 0}       cy={-TH-R*0.55} r={R}       fill={c1} />
      <circle cx={-R*0.80}  cy={-TH-R*0.25} r={R*0.82}  fill={c1} />
      <circle cx={ R*0.75}  cy={-TH-R*0.22} r={R*0.78}  fill={c1} />
      <circle cx={-R*0.42}  cy={-TH-R*1.10} r={R*0.74}  fill={c2} />
      <circle cx={ R*0.38}  cy={-TH-R*1.08} r={R*0.70}  fill={c2} />
      <circle cx={ 0}       cy={-TH-R*1.32} r={R*0.58}  fill={c3} />
      <circle cx={-R*0.18}  cy={-TH-R*0.75} r={R*0.65}  fill={c3} />
      <ellipse cx={-R*0.28} cy={-TH-R*1.15} rx={R*0.24} ry={R*0.17}
        fill="white" opacity="0.12" transform={`rotate(-30,${-R*0.28},${-TH-R*1.15})`} />
    </g>
  );
}

// ── DeadIsoTree — bare oak skeleton for abandoned sessions ────────────────────
function DeadIsoTree({ x, y, seed }) {
  const lean = (sr(seed, 7) - 3) * 0.8;
  return (
    <g transform={`translate(${x},${y})`}>
      <ellipse cx="5" cy="3" rx="9" ry="3.5" fill="rgba(0,0,0,0.15)" />
      <line x1="0" y1="0" x2={lean} y2="-38" stroke="#3a2010" strokeWidth="4.5" strokeLinecap="round" />
      <line x1={lean*0.55} y1="-22" x2={lean*0.55-13} y2="-34" stroke="#3a2010" strokeWidth="3" strokeLinecap="round" />
      <line x1={lean*0.55} y1="-22" x2={lean*0.55+11} y2="-32" stroke="#3a2010" strokeWidth="3" strokeLinecap="round" />
      <line x1={lean*0.80} y1="-31" x2={lean*0.80-8}  y2="-42" stroke="#3a2010" strokeWidth="2" strokeLinecap="round" />
      <line x1={lean*0.80} y1="-31" x2={lean*0.80+7}  y2="-40" stroke="#3a2010" strokeWidth="2" strokeLinecap="round" />
      <line x1={lean*0.55-13} y1="-34" x2={lean*0.55-16} y2="-40" stroke="#3a2010" strokeWidth="1.5" strokeLinecap="round" />
      <line x1={lean*0.55+11} y1="-32" x2={lean*0.55+14} y2="-38" stroke="#3a2010" strokeWidth="1.5" strokeLinecap="round" />
    </g>
  );
}

function IsoTree({ x, y, minutes, seed, dead }) {
  if (dead) return <DeadIsoTree x={x} y={y} seed={seed} />;
  return <OakTree x={x} y={y} minutes={minutes} seed={seed} />;
}

// ── Tree info popup ───────────────────────────────────────────────────────────
function TreePopup({ popup, onClose }) {
  const { tree, x, y } = popup;

  const fmtDate = (ts) => new Date(ts).toLocaleString('en-US', {
    month: 'short', day: 'numeric', year: 'numeric',
    hour: 'numeric', minute: '2-digit', hour12: true,
  });

  const fmtDur = (min) => {
    if (min === 0) return 'less than a minute';
    if (min < 60) return `${min} min`;
    const h = Math.floor(min / 60), m = min % 60;
    return m ? `${h}h ${m}m` : `${h}h`;
  };

  const pw = 210;
  const left = Math.max(8, Math.min(x - pw / 2, window.innerWidth - pw - 8));
  const top  = Math.max(8, y - 175);

  return (
    <div className="tree-popup-overlay" onClick={onClose}>
      <div className="tree-popup" style={{ left, top }} onClick={e => e.stopPropagation()}>
        <button className="tree-popup-close" onClick={onClose}>×</button>
        <div className="tree-popup-tree">
          {tree.dead ? (
            <svg width="52" height="58" viewBox="-26 -50 52 60" overflow="visible">
              <DeadIsoTree x={0} y={0} seed={tree.id} />
            </svg>
          ) : (
            <svg width="68" height="72" viewBox="-38 -68 76 80" overflow="visible">
              <OakTree x={0} y={0} minutes={tree.minutes} seed={tree.id} />
            </svg>
          )}
        </div>
        <div className="tree-popup-rows">
          {tree.dead ? (
            <>
              <div className="tree-popup-row">
                <span className="tree-popup-key">Died</span>
                <span className="tree-popup-val">{fmtDate(tree.id)}</span>
              </div>
              <div className="tree-popup-row">
                <span className="tree-popup-key">Studied for</span>
                <span className="tree-popup-val">{fmtDur(tree.minutes)}</span>
              </div>
            </>
          ) : (
            <>
              <div className="tree-popup-row">
                <span className="tree-popup-key">Planted</span>
                <span className="tree-popup-val">{fmtDate(tree.id)}</span>
              </div>
              <div className="tree-popup-row">
                <span className="tree-popup-key">Session</span>
                <span className="tree-popup-val">{fmtDur(tree.minutes)}</span>
              </div>
            </>
          )}
        </div>
      </div>
    </div>
  );
}

// ── Isometric forest ──────────────────────────────────────────────────────────
function IsometricForest({ forest, onTreeClick }) {
  const { positions, isoPos, N, E, S, W, vbX, vbW, vbH } = buildForestLayout(forest.length);

  const items = forest
    .map((tree, i) => {
      const [col, row] = positions[i];
      const base = isoPos(col, row);
      const jx = (sr(tree.id, 25) - 12);   // –12 … +12 px natural scatter
      const jy = (sr(tree.id * 7, 13) - 6); // –6  … +6  px
      return { tree, col, row, x: base.x + jx, y: base.y + jy };
    })
    .sort((a, b) => (a.col + a.row) - (b.col + b.row)); // painter's order

  return (
    <svg viewBox={`${vbX} 0 ${vbW} ${vbH}`} className="iso-forest-svg">
      <Platform N={N} E={E} S={S} W={W} />
      {items.map(({ tree, x, y }) => (
        <g
          key={tree.id}
          style={{ cursor: 'pointer' }}
          onClick={e => { e.stopPropagation(); onTreeClick(tree, e.clientX, e.clientY); }}
        >
          <IsoTree x={x} y={y} minutes={tree.minutes} seed={tree.id} dead={tree.dead} />
          <ellipse cx={x} cy={y - 18} rx={22} ry={30} fill="transparent" />
        </g>
      ))}
    </svg>
  );
}

// ── Daily view ───────────────────────────────────────────────────────────────
function DayTimeline({ trees, dayKey }) {
  const getNycMinuteOfDay = (ts) => {
    const parts = new Intl.DateTimeFormat('en-US', {
      timeZone: 'America/New_York', hour: 'numeric', minute: 'numeric', hour12: false,
    }).formatToParts(new Date(ts));
    const h = parseInt(parts.find(p => p.type === 'hour')?.value ?? '0');
    const m = parseInt(parts.find(p => p.type === 'minute')?.value ?? '0');
    return h * 60 + m;
  };

  const clipId = `tl-${dayKey}`;
  const W = 1440, B = 40; // W = minutes in a day, B = bar height in SVG units

  return (
    <svg className="day-timeline-svg" viewBox={`0 0 ${W} 58`} preserveAspectRatio="none">
      <defs>
        <clipPath id={clipId}>
          <rect x="0" y="0" width={W} height={B} rx="5" />
        </clipPath>
      </defs>
      {/* Untracked background */}
      <rect x="0" y="0" width={W} height={B} rx="5" fill="rgba(255,255,255,0.08)" />
      {/* Session blocks — width in SVG units = minutes, so 1 unit = 1 minute */}
      <g clipPath={`url(#${clipId})`}>
        {trees.map(tree => {
          const end   = getNycMinuteOfDay(tree.id);
          const start = Math.max(0, end - tree.minutes);
          return (
            <rect
              key={tree.id}
              x={start} y="0"
              width={Math.max(end - start, 4)}
              height={B}
              fill={tree.dead ? '#c04030' : '#4ec86a'}
              opacity="0.88"
            />
          );
        })}
      </g>
      {/* Hourly dividers — heavier every 6 hours */}
      {Array.from({ length: 23 }, (_, i) => i + 1).map(h => (
        <line
          key={h}
          x1={h * 60} y1="0" x2={h * 60} y2={B}
          stroke="rgba(0,0,0,0.18)"
          strokeWidth={h % 6 === 0 ? 3 : 1.5}
        />
      ))}
      {/* Labels at 12a, 6a, 12p, 6p, 12a */}
      {[0, 6, 12, 18, 24].map(h => (
        <text
          key={h}
          x={h * 60} y="55"
          textAnchor={h === 0 ? 'start' : h === 24 ? 'end' : 'middle'}
          fontSize="11"
          fill="rgba(255,255,255,0.28)"
          fontFamily="Inter,sans-serif"
        >
          {h === 0 || h === 24 ? '12a' : h === 12 ? '12p' : `${h < 12 ? h : h - 12}${h < 12 ? 'a' : 'p'}`}
        </text>
      ))}
    </svg>
  );
}

function DailyView({ forest, onTreeClick }) {
  const toKey = (ts) =>
    new Date(ts).toLocaleDateString('en-CA', { timeZone: 'America/New_York' });

  const groups = {};
  for (const tree of forest) {
    const k = toKey(tree.id);
    (groups[k] = groups[k] || []).push(tree);
  }

  const todayKey     = toKey(Date.now());
  const yesterdayKey = toKey(Date.now() - 86400000);

  const fmtLabel = (key) => {
    if (key === todayKey)     return 'Today';
    if (key === yesterdayKey) return 'Yesterday';
    return new Date(key + 'T12:00:00').toLocaleDateString('en-US', {
      weekday: 'short', month: 'short', day: 'numeric',
    });
  };

  const days = Object.entries(groups).sort(([a], [b]) => b.localeCompare(a));

  return (
    <div className="daily-view">
      {days.map(([key, trees]) => {
        const mins = trees.reduce((s, t) => s + t.minutes, 0);
        const live = trees.filter(t => !t.dead).length;
        const dead = trees.filter(t =>  t.dead).length;
        return (
          <div key={key} className="daily-card">
            <div className="daily-card-header">
              <span className="daily-date">{fmtLabel(key)}</span>
              <span className="daily-meta">
                <span className="daily-meta-val">{mins}</span> min
                {live > 0 && <><span className="daily-meta-dot">·</span>{live} 🌳</>}
                {dead > 0 && <><span className="daily-meta-dot">·</span>{dead} 🥀</>}
              </span>
            </div>
            <DayTimeline trees={trees} dayKey={key} />
            <div className="daily-trees-row">
              {trees.map(tree => (
                <div
                  key={tree.id}
                  className="daily-tree-item"
                  onClick={(e) => onTreeClick(tree, e.clientX, e.clientY)}
                >
                  <svg width="36" height="44" viewBox="-22 -50 44 58" overflow="visible">
                    {tree.dead
                      ? <DeadIsoTree x={0} y={0} seed={tree.id} />
                      : <OakTree x={0} y={0} minutes={tree.minutes} seed={tree.id} />
                    }
                  </svg>
                </div>
              ))}
            </div>
          </div>
        );
      })}
    </div>
  );
}

// ── Focus dial (Forest-style) ────────────────────────────────────────────────
const DIAL_R = 134;                 // progress ring radius
const DISC_R = 112;                 // cream disc radius
const RING_C = 2 * Math.PI * DIAL_R;
const TREE_BASE = { x: 150, y: 212 };
const TREE_ZOOM = 2.3;              // OakTree is drawn small; enlarge for the dial
const MIN_T = 5, MAX_T = 120, STEP = 5;

const sizeFrac = (m) => (0.6 + Math.min(m, 60) / 60 * 0.8) / 1.4;

const QUOTES = [
  'Put down your phone. Let it grow.',
  'Every quiet minute is a new leaf.',
  'Stay with it — roots take time.',
  'Slow and steady grows the forest.',
  'You are doing beautifully. Keep going.',
];

function Sprout() {
  return (
    <g>
      <path d="M0,2 C0,-8 0,-16 0,-24" stroke="#5f8f2f" strokeWidth="3" strokeLinecap="round" fill="none" />
      <path d="M0,-17 C-5,-28 -19,-29 -23,-21 C-15,-14 -6,-14 0,-17Z" fill="#79bd4a" />
      <path d="M0,-21 C5,-32 19,-33 23,-25 C15,-18 6,-18 0,-21Z" fill="#94d35e" />
    </g>
  );
}

function FocusDial({ phase, ringFrac, minutes, growth, dragging, svgRef, svgProps }) {
  const setup   = phase === PHASE.SETUP;
  const growing = phase === PHASE.GROWING;
  const dead    = phase === PHASE.DEAD;

  const knobA = ringFrac * 2 * Math.PI - Math.PI / 2;
  const kx = 150 + DIAL_R * Math.cos(knobA);
  const ky = 150 + DIAL_R * Math.sin(knobA);

  const showSprout = growing && growth < 0.08;
  const treeScale = TREE_ZOOM * sizeFrac(minutes) * (growing ? 0.22 + 0.78 * growth : 1);

  const ringTransition = dragging
    ? 'none'
    : growing ? 'stroke-dashoffset 1s linear' : 'stroke-dashoffset 0.6s cubic-bezier(0.22,1,0.36,1)';

  return (
    <div className={`dial dial--${phase}${dragging ? ' is-dragging' : ''}`}>
      <svg ref={svgRef} viewBox="0 0 300 300" className="dial-svg" {...svgProps}>
        <defs>
          <radialGradient id="dialDisc" cx="50%" cy="34%" r="72%">
            <stop offset="0%" stopColor="#fdf7e6" />
            <stop offset="100%" stopColor="#eedfbd" />
          </radialGradient>
          <radialGradient id="dialDiscDead" cx="50%" cy="34%" r="72%">
            <stop offset="0%" stopColor="#ece4d8" />
            <stop offset="100%" stopColor="#cdbfac" />
          </radialGradient>
          <linearGradient id="dialSoil" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor="#b9855a" />
            <stop offset="100%" stopColor="#7d5031" />
          </linearGradient>
          <clipPath id="dialDiscClip"><circle cx="150" cy="150" r={DISC_R} /></clipPath>
          <filter id="dialKnobShadow" x="-50%" y="-50%" width="200%" height="200%">
            <feDropShadow dx="0" dy="2" stdDeviation="3" floodColor="#0b3328" floodOpacity="0.35" />
          </filter>
          <filter id="dialDiscShadow" x="-20%" y="-20%" width="140%" height="140%">
            <feDropShadow dx="0" dy="10" stdDeviation="12" floodColor="#0b3328" floodOpacity="0.28" />
          </filter>
        </defs>

        {/* Soft breathing halo */}
        <circle className="dial-halo" cx="150" cy="150" r="146" />

        {/* Track + progress */}
        <circle cx="150" cy="150" r={DIAL_R} fill="none" className="dial-track" strokeWidth="10" />
        <circle
          cx="150" cy="150" r={DIAL_R} fill="none"
          className="dial-progress" strokeWidth="10" strokeLinecap="round"
          strokeDasharray={RING_C}
          strokeDashoffset={RING_C * (1 - Math.max(ringFrac, 0.0001))}
          transform="rotate(-90 150 150)"
          style={{ transition: ringTransition }}
        />

        {/* Disc */}
        <circle cx="150" cy="150" r={DISC_R} fill={dead ? 'url(#dialDiscDead)' : 'url(#dialDisc)'}
          filter="url(#dialDiscShadow)" className="dial-disc" />

        {/* Soil mound */}
        <g clipPath="url(#dialDiscClip)">
          <ellipse cx="150" cy="268" rx="160" ry="78" fill="#6f4529" />
          <ellipse cx="150" cy="250" rx="118" ry="50" fill="url(#dialSoil)" />
          <ellipse cx="150" cy="232" rx="84" ry="26" fill={dead ? '#a48a6d' : '#c39064'} />
          <ellipse cx="150" cy="216" rx="52" ry="9" fill={dead ? '#9c8a74' : '#86c25e'} opacity="0.9" />
          <ellipse cx="138" cy="213" rx="24" ry="3.5" fill="#ffffff" opacity={dead ? 0.08 : 0.22} />
        </g>

        {/* Tree */}
        <g
          className="dial-tree"
          style={{
            transform: `translate(${TREE_BASE.x}px, ${TREE_BASE.y}px) scale(${dead ? TREE_ZOOM * 1.25 : treeScale})`,
            transition: growing ? 'transform 1s linear' : 'transform 0.7s cubic-bezier(0.22,1,0.36,1)',
          }}
        >
          <g className="dial-sway">
            <g className="dial-layer" style={{ opacity: showSprout ? 1 : 0 }}>
              <g style={{ transform: 'scale(1.1)' }}><Sprout /></g>
            </g>
            <g className="dial-layer" style={{ opacity: showSprout || dead ? 0 : 1 }}>
              <OakTree x={0} y={0} minutes={minutes} sizeMinutes={60} seed={42} />
            </g>
            <g className="dial-layer" style={{ opacity: dead ? 1 : 0 }}>
              <g style={{ transform: 'scale(0.82)' }}><DeadIsoTree x={0} y={0} seed={7} /></g>
            </g>
          </g>
        </g>

        {/* Knob */}
        {setup && (
          <g className="dial-knob" filter="url(#dialKnobShadow)">
            <circle cx={kx} cy={ky} r="14" fill="#ffffff" />
            <circle cx={kx} cy={ky} r="4.5" fill="#3f9e84" />
          </g>
        )}
      </svg>
    </div>
  );
}

// Well-spread pseudo-random value in [0, 1) for a given integer
const hash01 = (n) => { const x = Math.sin(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };

function GardenMotes() {
  return (
    <div className="garden-motes" aria-hidden="true">
      {Array.from({ length: 16 }, (_, i) => (
        <span
          key={i}
          style={{
            '--x': `${(hash01(i + 1) * 100).toFixed(1)}%`,
            '--s': `${(2.5 + hash01(i + 41) * 3.5).toFixed(1)}px`,
            '--d': `${(16 + hash01(i + 83) * 16).toFixed(1)}s`,
            '--delay': `-${(hash01(i + 127) * 30).toFixed(1)}s`,
            '--drift': `${(hash01(i + 173) * 80 - 40).toFixed(0)}px`,
          }}
        />
      ))}
    </div>
  );
}

const fmtClock = (s) => `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;

// ── Main GardenApp ────────────────────────────────────────────────────────────
function GardenApp() {
  const [phase, setPhase]               = useState(PHASE.SETUP);
  const [selectedTime, setSelectedTime] = useState(() => {
    const saved = parseInt(localStorage.getItem('garden_last_minutes') || '', 10);
    return saved >= MIN_T && saved <= MAX_T ? saved : 25;
  });
  const [timeLeft, setTimeLeft]         = useState(0);
  const [isDragging, setIsDragging]     = useState(false);
  const [confirmGiveUp, setConfirmGiveUp] = useState(false);
  const [quoteIdx, setQuoteIdx]         = useState(0);
  const [forest, setForest]             = useState(() => {
    try { return JSON.parse(localStorage.getItem('garden_forest') || '[]'); }
    catch { return []; }
  });
  const [timeFilter, setTimeFilter]     = useState('all');
  const [view, setView]                 = useState('forest');
  const [popup, setPopup]               = useState(null);
  const dialRef      = useRef(null);
  const totalTimeRef = useRef(0);
  const endAtRef     = useRef(0);
  const timeLeftRef  = useRef(0);
  const killTreeRef  = useRef(null);
  const selectedRef  = useRef(selectedTime);
  selectedRef.current = selectedTime;

  const progress = totalTimeRef.current > 0
    ? (totalTimeRef.current - timeLeft) / totalTimeRef.current : 0;

  // Wall-clock countdown: stays accurate even if ticks are delayed
  useEffect(() => {
    if (phase !== PHASE.GROWING) return;
    const tick = () => setTimeLeft(Math.max(0, Math.ceil((endAtRef.current - Date.now()) / 1000)));
    const id = setInterval(tick, 250);
    return () => clearInterval(id);
  }, [phase]);

  useEffect(() => {
    if (phase !== PHASE.GROWING || timeLeft !== 0 || totalTimeRef.current === 0) return;
    const minutes = Math.round(totalTimeRef.current / 60);
    const newTree = { id: Date.now(), minutes };
    const midnight      = nycMidnightMs();
    const plantedToday  = forest.filter(t => !t.dead && t.id >= midnight).length;
    const ordinal       = plantedToday + 1;
    setForest(prev => {
      const updated = [...prev, newTree];
      localStorage.setItem('garden_forest', JSON.stringify(updated));
      return updated;
    });
    fetch('https://prachiwebappbackend.onrender.com/api/notify/tree-planted', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ minutes, ordinal }),
    }).catch(() => {});
    setPhase(PHASE.COMPLETE);
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [phase, timeLeft]);

  useEffect(() => { timeLeftRef.current = timeLeft; }, [timeLeft]);

  useEffect(() => {
    if (phase !== PHASE.GROWING) return;
    const onVis = () => { if (document.hidden) killTreeRef.current?.(); };
    document.addEventListener('visibilitychange', onVis);
    return () => document.removeEventListener('visibilitychange', onVis);
  }, [phase]);

  // Let the app shell know when we're in immersive focus mode
  useEffect(() => {
    window.dispatchEvent(new CustomEvent('garden:focus', { detail: phase === PHASE.GROWING }));
  }, [phase]);
  useEffect(() => () => window.dispatchEvent(new CustomEvent('garden:focus', { detail: false })), []);

  // Gently rotate the encouragement line while growing
  useEffect(() => {
    if (phase !== PHASE.GROWING) return;
    const id = setInterval(() => setQuoteIdx(i => (i + 1) % QUOTES.length), 18000);
    return () => clearInterval(id);
  }, [phase]);

  // "Give up" needs a second tap, like the real thing
  useEffect(() => {
    if (!confirmGiveUp) return;
    const t = setTimeout(() => setConfirmGiveUp(false), 3200);
    return () => clearTimeout(t);
  }, [confirmGiveUp]);

  const killTree = () => {
    const elapsedMinutes = Math.max(0, Math.round((totalTimeRef.current - timeLeftRef.current) / 60));
    const deadTree = { id: Date.now(), minutes: elapsedMinutes, dead: true };
    const midnight  = nycMidnightMs();
    const deadToday = forest.filter(t => t.dead && t.id >= midnight).length;
    const ordinal   = deadToday + 1;
    setForest(prev => {
      const updated = [...prev, deadTree];
      localStorage.setItem('garden_forest', JSON.stringify(updated));
      return updated;
    });
    setPhase(PHASE.DEAD);
    fetch('https://prachiwebappbackend.onrender.com/api/notify/tree-died', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ minutes: elapsedMinutes, ordinal }),
    }).catch(() => {});
  };
  killTreeRef.current = killTree;

  const startSession = () => {
    if (selectedTime < MIN_T) return;
    localStorage.setItem('garden_last_minutes', String(selectedTime));
    totalTimeRef.current = selectedTime * 60;
    endAtRef.current = Date.now() + selectedTime * 60 * 1000;
    setTimeLeft(selectedTime * 60);
    setQuoteIdx(Math.floor(Math.random() * QUOTES.length));
    setConfirmGiveUp(false);
    setPhase(PHASE.GROWING);
  };
  const resetToSetup = () => { totalTimeRef.current = 0; setTimeLeft(0); setPhase(PHASE.SETUP); };

  const onGiveUp = () => {
    if (confirmGiveUp) { setConfirmGiveUp(false); killTree(); }
    else setConfirmGiveUp(true);
  };

  // ── Dial interaction ──
  const setMinutes = (m) => {
    const next = Math.max(MIN_T, Math.min(MAX_T, m));
    if (next !== selectedRef.current) {
      navigator.vibrate?.(4);
      setSelectedTime(next);
    }
  };

  const pointToMinutes = (clientX, clientY) => {
    const rect = dialRef.current.getBoundingClientRect();
    const dx = clientX - (rect.left + rect.width / 2);
    const dy = clientY - (rect.top + rect.height / 2);
    const deg = ((Math.atan2(dx, -dy) * 180 / Math.PI) + 360) % 360;
    let m = Math.round((deg / 360 * MAX_T) / STEP) * STEP;
    const prev = selectedRef.current;
    // Don't wrap across 12 o'clock: pin to the end you came from
    if (prev >= MAX_T - 30 && m <= 30) m = MAX_T;
    if (prev <= MIN_T + 25 && m >= MAX_T - 25) m = MIN_T;
    return m === 0 ? MAX_T : m;
  };

  const onDialPointerDown = (e) => {
    if (phase !== PHASE.SETUP || !dialRef.current) return;
    const rect = dialRef.current.getBoundingClientRect();
    const scale = rect.width / 300;
    const dist = Math.hypot(e.clientX - (rect.left + rect.width / 2), e.clientY - (rect.top + rect.height / 2)) / scale;
    if (dist < 92) return; // inner disc isn't a handle
    e.preventDefault();
    e.currentTarget.setPointerCapture?.(e.pointerId);
    setIsDragging(true);
    setMinutes(pointToMinutes(e.clientX, e.clientY));
  };
  const onDialPointerMove = (e) => { if (isDragging) setMinutes(pointToMinutes(e.clientX, e.clientY)); };
  const onDialPointerUp = () => setIsDragging(false);

  const onDialKeyDown = (e) => {
    if (phase !== PHASE.SETUP) return;
    if (e.key === 'ArrowRight' || e.key === 'ArrowUp')   { e.preventDefault(); setMinutes(selectedTime + STEP); }
    if (e.key === 'ArrowLeft'  || e.key === 'ArrowDown') { e.preventDefault(); setMinutes(selectedTime - STEP); }
    if (e.key === 'Enter') startSession();
  };

  const totalMinutes = forest.reduce((s, t) => s + t.minutes, 0);
  const liveCount    = forest.filter(t => !t.dead).length;

  const activeDef      = TIME_FILTERS.find(f => f.key === timeFilter);
  const cutoff         = activeDef.ms ? Date.now() - activeDef.ms : 0;
  const filteredForest = forest.filter(t => t.id >= cutoff);
  const filteredMins   = filteredForest.reduce((s, t) => s + t.minutes, 0);
  const filteredLive   = filteredForest.filter(t => !t.dead).length;
  const filteredDead   = filteredForest.filter(t =>  t.dead).length;

  const sessionMinutes = Math.round(totalTimeRef.current / 60) || selectedTime;
  const ringFrac =
    phase === PHASE.SETUP    ? selectedTime / MAX_T :
    phase === PHASE.COMPLETE ? 1 :
    progress;

  const clock =
    phase === PHASE.SETUP    ? fmtClock(selectedTime * 60) :
    phase === PHASE.GROWING  ? fmtClock(timeLeft) :
    phase === PHASE.COMPLETE ? fmtClock(sessionMinutes * 60) :
    fmtClock(Math.max(0, totalTimeRef.current - timeLeftRef.current));

  const header = {
    [PHASE.SETUP]:    { eyebrow: 'Focus', title: 'Plant a tree', sub: 'Turn the ring to choose your time' },
    [PHASE.GROWING]:  { eyebrow: 'Growing', title: QUOTES[quoteIdx], sub: null, quote: true },
    [PHASE.COMPLETE]: { eyebrow: 'Well done', title: 'Your oak is planted', sub: `${sessionMinutes} minutes of quiet focus` },
    [PHASE.DEAD]:     { eyebrow: 'Session ended', title: 'Your tree withered', sub: 'It’s okay — every forest has a few. Try again.' },
  }[phase];

  return (
    <div className={`garden-app phase-${phase}`}>
      <GardenMotes />
      {popup && <TreePopup popup={popup} onClose={() => setPopup(null)} />}

      <section className="focus-stage" aria-live="polite">
        <header className="focus-header" key={`${phase}-${quoteIdx}`}>
          <p className="focus-eyebrow">{header.eyebrow}</p>
          <h1 className={`focus-title${header.quote ? ' is-quote' : ''}`}>{header.title}</h1>
          {header.sub && <p className="focus-sub">{header.sub}</p>}
        </header>

        <FocusDial
          phase={phase}
          ringFrac={ringFrac}
          minutes={phase === PHASE.SETUP ? selectedTime : sessionMinutes}
          growth={progress}
          dragging={isDragging}
          svgRef={dialRef}
          svgProps={{
            onPointerDown: onDialPointerDown,
            onPointerMove: onDialPointerMove,
            onPointerUp: onDialPointerUp,
            onPointerCancel: onDialPointerUp,
            onKeyDown: onDialKeyDown,
            tabIndex: phase === PHASE.SETUP ? 0 : -1,
            role: phase === PHASE.SETUP ? 'slider' : 'img',
            'aria-label': phase === PHASE.SETUP ? 'Focus time in minutes' : 'Tree growth',
            'aria-valuemin': phase === PHASE.SETUP ? MIN_T : undefined,
            'aria-valuemax': phase === PHASE.SETUP ? MAX_T : undefined,
            'aria-valuenow': phase === PHASE.SETUP ? selectedTime : undefined,
          }}
        />

        <div className={`focus-clock${phase === PHASE.DEAD ? ' is-muted' : ''}`} aria-label={`${clock} remaining`}>
          {clock.split('').map((ch, i) => (
            <span key={i} className={ch === ':' ? 'clock-colon' : 'clock-digit'}>{ch}</span>
          ))}
        </div>

        <div className="focus-actions">
          {phase === PHASE.SETUP && (
            <button className="btn-plant" onClick={startSession}>Plant</button>
          )}
          {phase === PHASE.GROWING && (
            <button className={`btn-giveup${confirmGiveUp ? ' is-confirming' : ''}`} onClick={onGiveUp}>
              {confirmGiveUp ? 'Tap again to give up' : 'Give up'}
            </button>
          )}
          {phase === PHASE.COMPLETE && (
            <>
              <div className="focus-stats">
                <div><strong>{liveCount}</strong><span>{liveCount === 1 ? 'tree' : 'trees'}</span></div>
                <i />
                <div><strong>{totalMinutes}</strong><span>minutes</span></div>
              </div>
              <button className="btn-plant" onClick={resetToSetup}>Plant another</button>
            </>
          )}
          {phase === PHASE.DEAD && (
            <button className="btn-plant" onClick={resetToSetup}>Try again</button>
          )}
        </div>
      </section>

      {phase !== PHASE.GROWING && (
        <section className="forest-section">
          <div className="forest-head">
            <p className="focus-eyebrow">Your forest</p>
            <h2 className="forest-title">Every session, a tree</h2>
          </div>
          {forest.length === 0 ? (
            <p className="forest-empty">No trees yet — complete a session to grow your first oak.</p>
          ) : (
            <>
              <div className="forest-controls">
                <div className="view-toggle">
                  <button className={`view-tab${view === 'forest' ? ' active' : ''}`} onClick={() => setView('forest')}>Forest</button>
                  <button className={`view-tab${view === 'daily'  ? ' active' : ''}`} onClick={() => setView('daily')}>Daily</button>
                </div>

                <div className="forest-filter-bar">
                  {TIME_FILTERS.map(f => (
                    <button
                      key={f.key}
                      className={`filter-pill${timeFilter === f.key ? ' active' : ''}`}
                      onClick={() => setTimeFilter(f.key)}
                    >
                      {f.label}
                    </button>
                  ))}
                </div>
              </div>

              {filteredForest.length === 0 ? (
                <p className="forest-empty">No trees in this period.</p>
              ) : view === 'forest' ? (
                <div className="iso-forest-wrap">
                  <IsometricForest
                    forest={filteredForest}
                    onTreeClick={(tree, x, y) => setPopup({ tree, x, y })}
                  />
                </div>
              ) : (
                <DailyView
                  forest={filteredForest}
                  onTreeClick={(tree, x, y) => setPopup({ tree, x, y })}
                />
              )}

              <div className="forest-stats-bar">
                <span className="fstat"><span className="fstat-val">{filteredMins}</span> min</span>
                <span className="fstat-dot" />
                <span className="fstat"><span className="fstat-val">{filteredLive}</span> {filteredLive === 1 ? 'tree' : 'trees'}</span>
                {filteredDead > 0 && (
                  <>
                    <span className="fstat-dot" />
                    <span className="fstat"><span className="fstat-val">{filteredDead}</span> withered</span>
                  </>
                )}
              </div>
            </>
          )}
        </section>
      )}
    </div>
  );
}

export default GardenApp;
