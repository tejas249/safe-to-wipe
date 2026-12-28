import type { Metadata } from "next";
import { Footer, Nav } from "@/components/Chrome";

export const metadata: Metadata = { title: "Privacy policy", description: "What Safe to Wipe and this website do with your information." };

export default function Privacy() {
  return (
    <>
      <Nav />
      <main className="band"><div className="prose">
        <h1>Privacy policy</h1>
        <p className="soft">Last updated 27 December 2026</p>
        <h2>The app</h2>
        <p>Safe to Wipe reads files and folders on your Mac to find things you might lose. All of this happens on your Mac. The app does not collect, upload or share anything, and it has no account, analytics or advertising.</p>
        <h2>What the app saves</h2>
        <p>It saves the list of projects and folders you choose to ignore, in its own settings on your Mac. Scan results are kept only while the app is open.</p>
        <h2>This website</h2>
        <p>This site sets no cookies and has no analytics or tracking. Like any website, the company that hosts it may keep short-term technical logs, such as IP addresses.</p>
        <h2>If you join the beta</h2>
        <p>The sign-up form is run by a separate form service, which stores your answers for us under its own privacy policy. We use your email address only to send you the beta and ask for feedback. To have it deleted, reply to any of those emails.</p>
      </div></main>
      <Footer />
    </>
  );
}
