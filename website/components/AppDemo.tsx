"use client";

import { useState } from "react";

type Severity = "loss" | "check";
type Category = "Code" | "Files" | "Keys";
type Finding = { id: string; category: Category; severity: Severity; title: string; detail: string };
type Place = { name: string; path: string; findings: Finding[] };

const places: Place[] = [
  {
    name: "client-website",
    path: "~/Developer/client-website",
    findings: [
      { id: "cw1", category: "Code", severity: "loss", title: "Exists only on this Mac", detail: "No remote is set up. Push it to GitHub or similar." },
      { id: "cw2", category: "Code", severity: "loss", title: "3 uncommitted changes", detail: "Commit and push, or copy the files elsewhere." },
      { id: "cw3", category: "Keys", severity: "check", title: ".env", detail: "May hold passwords or keys. Save a copy somewhere safe if you still need it." },
    ],
  },
  {
    name: "Pictures",
    path: "~/Pictures",
    findings: [
      { id: "p1", category: "Files", severity: "loss", title: "214 files with no backup found, 897.6 MB", detail: "Copy them somewhere, or tick this if you know they are backed up." },
    ],
  },
  {
    name: "recipe-app",
    path: "~/Developer/recipe-app",
    findings: [
      { id: "r1", category: "Code", severity: "loss", title: "12 unpushed commits", detail: "Push your branches. Based on the last time this project contacted its remote." },
    ],
  },
  {
    name: "Documents",
    path: "~/Documents",
    findings: [
      { id: "d1", category: "Files", severity: "check", title: "38 files in Time Machine", detail: "Unchanged since the last backup. Keep that disk and check that it opens." },
    ],
  },
  {
    name: "SSH keys",
    path: "~/.ssh",
    findings: [
      { id: "s1", category: "Keys", severity: "check", title: "id_ed25519", detail: "Copy it to your new Mac, or remove it from GitHub and your servers." },
    ],
  },
];

const manual = [
  { id: "m1", title: "Paid apps", detail: "Deactivate licenses that are limited to a number of Macs." },
  { id: "m2", title: "Accounts", detail: "Sign out of iCloud, Messages and your browsers." },
];

const filters = ["All", "Code", "Files", "Keys"] as const;
const CHECKLIST = "checklist";

export function StatusIcon({ status, size = 18 }: { status: Severity | "done"; size?: number }) {
  if (status === "done")
    return (
      <svg width={size} height={size} viewBox="0 0 18 18" role="img" aria-label="Done">
        <circle cx="9" cy="9" r="8" fill="var(--ok)" />
        <path d="m5.6 9.3 2.3 2.3 4.5-5" fill="none" stroke="var(--on)" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
      </svg>
    );
  if (status === "loss")
    return (
      <svg width={size} height={size} viewBox="0 0 18 18" role="img" aria-label="Would be lost">
        <circle cx="9" cy="9" r="8" fill="var(--red)" />
        <path d="M9 4.8v5M9 12.9v.1" stroke="var(--on)" strokeWidth="2" strokeLinecap="round" />
      </svg>
    );
  return (
    <svg width={size} height={size} viewBox="0 0 18 18" role="img" aria-label="Worth a look">
      <circle cx="9" cy="9" r="7.4" fill="none" stroke="var(--amber)" strokeWidth="1.3" />
      <path d="M4.4 9C6.600 5.600 11.400 5.600 13.600 9 11.400 12.400 6.600 12.400 4.400 9z" fill="none" stroke="var(--amber)" strokeWidth="1.2" strokeLinejoin="round" />
      <circle cx="9" cy="9" r="1.5" fill="var(--amber)" />
    </svg>
  );
}

export default function AppDemo() {
  const [done, setDone] = useState<ReadonlySet<string>>(new Set());
  const [filter, setFilter] = useState<(typeof filters)[number]>("All");
  const [selected, setSelected] = useState(places[0].name);

  const left = (p: Place) => p.findings.filter((f) => !done.has(f.id));
  const status = (p: Place): Severity | "done" => {
    const open = left(p);
    if (open.length === 0) return "done";
    return open.some((f) => f.severity === "loss") ? "loss" : "check";
  };
  const count = (c: (typeof filters)[number]) =>
    places.filter((p) => left(p).some((f) => c === "All" || f.category === c)).length;

  const toggle = (ids: string[], on: boolean) =>
    setDone((old) => {
      const next = new Set(old);
      ids.forEach((id) => (on ? next.add(id) : next.delete(id)));
      return next;
    });

  const placesLeft = count("All");
  const manualLeft = manual.filter((m) => !done.has(m.id)).length;
  const anyLoss = places.some((p) => status(p) === "loss");
  const verdict = anyLoss
    ? { kind: "loss", title: "Don’t wipe yet" }
    : placesLeft > 0
      ? { kind: "check", title: "Almost there" }
      : manualLeft > 0
        ? { kind: "manual", title: "Scan list is clear" }
        : { kind: "done", title: "Ready to wipe" };
  const subtitle =
    placesLeft > 0
      ? `${placesLeft} ${placesLeft === 1 ? "place" : "places"} left to deal with`
      : manualLeft > 0
        ? `${manualLeft} ${manualLeft === 1 ? "thing" : "things"} left to check yourself`
        : "Everything on your list is dealt with.";

  const shown = places.filter((p) => filter === "All" || p.findings.some((f) => f.category === filter));
  const place = places.find((p) => p.name === selected);
  const allDone = place ? left(place).length === 0 : false;

  return (
    <div className="app" role="group" aria-label="Interactive demo of Safe to Wipe with made-up data">
      <div className="app-bar" aria-hidden="true">
        <i /><i /><i />
        <span>Safe to Wipe?</span>
      </div>

      <div className={`app-head is-${verdict.kind}`}>
        <VerdictIcon kind={verdict.kind} />
        <div aria-live="polite">
          <strong>{verdict.title}</strong>
          <span>{subtitle}</span>
        </div>
        <button type="button" className="app-btn" onClick={() => { setDone(new Set()); setFilter("All"); setSelected(places[0].name); }}>
          Start over
        </button>
      </div>

      <div className="app-body">
        <div className="app-list">
          <div className="app-chips">
            {filters.map((f) => (
              <button type="button" key={f} aria-pressed={filter === f} onClick={() => setFilter(f)}>
                {f} <span>{count(f)}</span>
              </button>
            ))}
          </div>
          <ul>
            {shown.map((p) => (
              <li key={p.name}>
                <button type="button" aria-current={selected === p.name} onClick={() => setSelected(p.name)}>
                  <StatusIcon status={status(p)} />
                  <span>
                    <b>{p.name}</b>
                    <small>{left(p).map((f) => f.title).join(", ") || "Done"}</small>
                  </span>
                </button>
              </li>
            ))}
            <li className="app-last">
              <button type="button" aria-current={selected === CHECKLIST} onClick={() => setSelected(CHECKLIST)}>
                {manualLeft === 0 ? <StatusIcon status="done" /> : <ListIcon />}
                <span><b>Check these yourself</b></span>
                {manualLeft > 0 && <em>{manualLeft}</em>}
              </button>
            </li>
          </ul>
        </div>

        <div className="app-detail">
          <h3>{place ? place.name : "Check these yourself"}</h3>
          <p>{place ? place.path : "The scan can’t see these, so tick them off by hand."}</p>
          <div className="app-group">
            {(place ? place.findings : manual).map((f) => (
              <label key={f.id} className={done.has(f.id) ? "is-done" : undefined}>
                <input type="checkbox" checked={done.has(f.id)} onChange={(e) => toggle([f.id], e.target.checked)} />
                <span><b>{f.title}</b><small>{f.detail}</small></span>
              </label>
            ))}
          </div>
          {place && place.findings.length > 1 && (
            <button type="button" className="app-btn" onClick={() => toggle(place.findings.map((f) => f.id), !allDone)}>
              {allDone ? "Untick All" : "Tick All"}
            </button>
          )}
        </div>
      </div>
    </div>
  );
}

function ListIcon() {
  return (
    <svg width="18" height="18" viewBox="0 0 18 18" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round">
      <path d="M8 5h8M8 13h8M2 5l1.4 1.4L6 3.6" strokeLinejoin="round" />
      <circle cx="4" cy="13" r="1.9" />
    </svg>
  );
}

export function VerdictIcon({ kind, size = 40 }: { kind: string; size?: number }) {
  const common = { width: size, height: size, viewBox: "0 0 60 60", "aria-hidden": true } as const;
  const mark = { fill: "none", stroke: "var(--on)", strokeWidth: 6, strokeLinecap: "round", strokeLinejoin: "round" } as const;
  if (kind === "loss")
    return <svg {...common}><path fill="var(--red)" d="M19 3h22l16 16v22L41 57H19L3 41V19z" /><path {...mark} d="m21 21 18 18m0-18L21 39" /></svg>;
  if (kind === "check")
    return <svg {...common}><path fill="var(--amber)" stroke="var(--amber)" strokeWidth="6" strokeLinejoin="round" d="M30 7 56 52H4z" /><path {...mark} d="M30 23v13m0 9v.1" /></svg>;
  return <svg {...common}><circle cx="30" cy="30" r="27" fill="var(--fill)" /><path {...mark} d="m18 31 9 9 16-19" /></svg>;
}
