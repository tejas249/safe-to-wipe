import Link from "next/link";
import { Mark } from "./Mark";

export function Nav() {
  return (
    <nav className="nav glass" aria-label="Main">
      <Link className="brand" href="/">
        <Mark size={26} />
        Safe to Wipe
      </Link>
      <Link href="/#checks">What it checks</Link>
      <Link href="/#how">How it works</Link>
      <Link href="/#security">Security</Link>
      <Link href="/#questions">Questions</Link>
    </nav>
  );
}

export function Footer() {
  return (
    <footer className="footer">
      <div className="wrap">
        <Link className="brand" href="/"><Mark size={24} />Safe to Wipe</Link>
        <Link href="/#checks">What it checks</Link>
        <Link href="/#how">How it works</Link>
        <Link href="/#security">Security</Link>
        <Link href="/#questions">Questions</Link>
        <Link href="/privacy">Privacy policy</Link>
      </div>
    </footer>
  );
}
