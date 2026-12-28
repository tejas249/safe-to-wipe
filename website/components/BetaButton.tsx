import { betaUrl } from "@/lib/site";

/** Links to the sign-up form. Until one is set, it says so instead of leading nowhere. */
export default function BetaButton() {
  if (!betaUrl) return <span className="soon">Beta sign-ups open soon</span>;
  return <a className="btn" href={betaUrl}>Join the free beta</a>;
}
