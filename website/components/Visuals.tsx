import { StatusIcon, VerdictIcon } from "./AppDemo";
import { markPath } from "./Mark";

/** A branch whose last commits never left the Mac. */
export function CommitGraph() {
  return (
    <svg className="visual" viewBox="0 0 520 210" role="img" aria-label="A code history. The first four commits are on GitHub. The last three exist only on this Mac.">
      <rect x="306" y="14" width="200" height="182" rx="22" fill="var(--red-soft)" />
      <path d="M34 128h222c40 0 32-52 72-52h148" fill="none" stroke="var(--line-strong)" strokeWidth="5" />
      <path d="M306 84c6-5 13-8 22-8h148" fill="none" stroke="var(--red)" strokeWidth="5" />
      {[34, 104, 174, 244].map((x) => <circle key={x} cx={x} cy="128" r="13" fill="var(--safe)" />)}
      {[346, 411, 476].map((x) => <circle key={x} cx={x} cy="76" r="13" fill="var(--red)" />)}
      <text x="22" y="178">On GitHub</text>
      <text x="326" y="138" className="strong">Only on this Mac</text>
      <text x="326" y="164">3 unpushed commits</text>
    </svg>
  );
}

const folders = [
  { name: "Documents", files: 412, safe: 91 },
  { name: "Pictures", files: 1280, safe: 38 },
  { name: "Desktop", files: 64, safe: 12 },
];

export function FolderBars() {
  return (
    <div className="visual bars" role="img" aria-label="Example: most of Documents is backed up, but most of Pictures and Desktop is not.">
      {folders.map((f) => (
        <div key={f.name}>
          <p><b>{f.name}</b><span>{Math.round((f.files * (100 - f.safe)) / 100).toLocaleString("en-US")} files with no backup</span></p>
          <i><u style={{ width: `${f.safe}%` }} /></i>
        </div>
      ))}
      <p className="key"><span><i className="sw safe" />Backed up</span><span><i className="sw" />No backup found</span></p>
    </div>
  );
}

export function KeyList() {
  return (
    <ul className="visual keys">
      {[["id_ed25519", "SSH key"], ["client-website/.env", "Project secrets"], [".aws/credentials", "AWS login"], [".npmrc", "npm login"]].map(([file, kind]) => (
        <li key={file}><StatusIcon status="check" /><code>{file}</code><span>{kind}</span></li>
      ))}
    </ul>
  );
}

const services = [
  ["iCloud", "Checks each file, and spots uploads that haven’t finished."],
  ["Time Machine", "Counts a file as safe only if it hasn’t changed since the last backup."],
  ["Dropbox", "Finds your Dropbox folder and recognizes what’s inside."],
  ["Google Drive", "Recognizes its own folders, but not others you’ve told it to mirror."],
];

export function BackupTable() {
  return (
    <dl className="visual services">
      {services.map(([name, how]) => <div key={name}><dt>{name}</dt><dd>{how}</dd></div>)}
    </dl>
  );
}

export function ScanVisual() {
  return (
    <div className="step-art" aria-hidden="true">
      <b>Scanning…</b>
      <i className="progress"><u /></i>
      <span>Checking Projects</span>
    </div>
  );
}

export function SortVisual() {
  return (
    <div className="step-art rows" aria-hidden="true">
      <p><StatusIcon status="done" /><s>12 unpushed commits</s></p>
      <p><StatusIcon status="loss" />214 files with no backup</p>
      <p><StatusIcon status="check" />id_ed25519</p>
    </div>
  );
}

export function ReadyVisual() {
  return (
    <div className="step-art ready" aria-hidden="true">
      <VerdictIcon kind="done" size={56} />
      <b>Ready to wipe</b>
      <span>Everything on your list is dealt with.</span>
    </div>
  );
}

/** Everything happens inside the Mac; nothing reaches the internet. */
export function LocalOnly() {
  return (
    <svg className="local" viewBox="0 0 600 400" role="img" aria-label="Your files go into the app and the results go onto your screen, all inside your Mac. There is no connection to the internet.">
      <g fill="none" stroke="#8a8a8a" strokeWidth="3" strokeDasharray="3 9" strokeLinecap="round">
        <path d="M468 92a30 30 0 0 1 4-59 42 42 0 0 1 78 10 26 26 0 0 1 4 49z" />
      </g>
      <text x="511" y="72" textAnchor="middle" fill="#505050">Internet</text>
      <path d="M486 190c26-4 30-40 27-92" fill="none" stroke="#8a8a8a" strokeWidth="3" strokeDasharray="3 9" strokeLinecap="round" />
      <circle cx="512" cy="142" r="19" fill="#1d1d1d" />
      <path d="m503 133 18 18m0-18-18 18" stroke="#ffffff" strokeWidth="5" strokeLinecap="round" />
      <rect x="50" y="124" width="430" height="236" rx="18" fill="#1d1d1d" />
      <rect x="62" y="136" width="406" height="212" rx="8" fill="#fff" />
      <path d="M10 360h510l-22 24a14 14 0 0 1-10 4H42a14 14 0 0 1-10-4z" fill="#bcbcbc" />
      <path d="M220 360h90l-6 8h-78z" fill="#8f8f8f" />
      <g fill="#1d1d1d">
        <path d="M88 218a6 6 0 0 1 6-6h20l8 9h28a6 6 0 0 1 6 6v36a6 6 0 0 1-6 6H94a6 6 0 0 1-6-6z" />
        <rect x="376" y="212" width="66" height="57" rx="7" />
      </g>
      <g stroke="#fff" strokeWidth="4" strokeLinecap="round"><path d="M388 227h42M388 240h42M388 253h26" /></g>
      <path d={markPath} fill="#1d1d1d" transform="translate(229 203) scale(.75)" />
      <g stroke="#8a8a8a" strokeWidth="4" fill="none" strokeLinecap="round" strokeLinejoin="round">
        <path d="M172 240h38m-10-9 10 9-10 9M322 240h38m-10-9 10 9-10 9" />
      </g>
      <g fill="#1d1d1d" textAnchor="middle"><text x="122" y="298">Your files</text><text x="266" y="310">Safe to Wipe</text><text x="409" y="298">Your list</text></g>
    </svg>
  );
}
