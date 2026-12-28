import AppDemo, { VerdictIcon } from "@/components/AppDemo";
import { Footer, Nav } from "@/components/Chrome";
import DownloadButton from "@/components/DownloadButton";
import { Icon, type IconName } from "@/components/Icon";
import { repoUrl, version } from "@/lib/site";
import { BackupTable, CommitGraph, FolderBars, KeyList, LocalOnly, ReadyVisual, ScanVisual, SortVisual } from "@/components/Visuals";

const steps = [
  { title: "Scan your home folder", text: "Press Scan. The app looks through your projects, files, keys and backups, and shows what it’s checking.", art: <ScanVisual /> },
  { title: "Work through the list", text: "The biggest risks come first. Open a project in Finder or Terminal, save what matters, then tick it off.", art: <SortVisual /> },
  { title: "Wipe with confidence", text: "Finish the short checklist for what no scan can see. Then erase your Mac in System Settings.", art: <ReadyVisual /> },
];

const reads: [IconName, string, string][] = [
  ["folder", "Files and folders", "Names, sizes, dates and backup status, to count what isn’t backed up."],
  ["branch", "Git projects", "Branches, stashes and uncommitted changes. Git runs in a mode that avoids writing to your projects."],
  ["key", "Known key locations", "Files such as those in ~/.ssh are opened to confirm they hold a key. The contents are never shown or saved."],
  ["hidden", "Other secret files", "Files such as .env are found by name only and never opened."],
];

const questions = [
  ["Does it erase my Mac?", "No. It only tells you what to save first. When you’re ready, you erase the Mac yourself in System Settings."],
  ["Is it only for developers?", "No. The file and backup checks are useful to anyone. The code checks need Git, which comes with Apple’s free command line tools."],
  ["Does a clear list mean nothing will be lost?", "It means nothing is left on the list. The app can’t open your backup disk or see inside every app, which is why it asks you to confirm those parts yourself."],
  ["Why does macOS ask for access to my folders?", "macOS protects folders such as Desktop and Documents. If you say no, they’re listed as not checked, so you know the scan is incomplete."],
  ["Why isn’t it on the Mac App Store?", "App Store apps are limited in which files they can see, and this app needs to look through your whole home folder."],
  ["Why does macOS say the app can’t be verified?", "Apple only checks apps from developers who pay for its yearly program, and this beta isn’t part of it. The app’s code is public, so you can read it or build it yourself."],
  ["What does it cost?", "The beta is free."],
];

/** The logo's swipe, which the glass blurs as it passes in front. */
function Swipe() {
  return <svg className="swipe" viewBox="0 0 100 100" aria-hidden="true"><path d="M-10 97 97-10h13V3L3 110h-13z" /></svg>;
}

export default function Home() {
  return (
    <>
      <Nav />
      <header>
        <div className="wrap hero-text">
          <h1>Is your Mac safe to wipe?</h1>
          <p>Find unpushed code, files with no backup and forgotten keys before you sell, return or erase it.</p>
          <div className="actions">
            <DownloadButton />
            <a className="btn-text" href="#download">How to open it<Icon name="chevron" size={16} /></a>
          </div>
          <p className="fine">Free beta {version} for macOS 14 or later, on Intel and Apple silicon</p>
        </div>
        <div className="block wall stage">
          <Swipe />
          <AppDemo />
        </div>
        <p className="caption">Try it: tick things off and watch the answer change. This demo uses made-up data.</p>
      </header>

      <main>
        <section className="band" id="checks">
          <div className="wrap">
            <h2>Four things people lose when they wipe a Mac</h2>
            <div className="checks">
              <article>
                <div><Icon name="code" size={34} /><h3>Code that never left</h3><p>Every Git project in your home folder is checked for uncommitted changes, stashes and unpushed commits on any branch.</p></div>
                <CommitGraph />
              </article>
              <article>
                <div><Icon name="drive" size={34} /><h3>Files with no backup</h3><p>See how many files in each folder have no backup the app can find, and how big they are.</p></div>
                <FolderBars />
              </article>
              <article>
                <div><Icon name="key" size={34} /><h3>Keys and saved logins</h3><p>Some you’ll need on your next Mac. Others you should revoke before this one leaves your hands.</p></div>
                <KeyList />
              </article>
              <article>
                <div><Icon name="clock" size={34} /><h3>Backups that aren’t there</h3><p>If the app isn’t sure a file is backed up, it says so. A false alarm is better than a lost photo.</p></div>
                <BackupTable />
              </article>
            </div>
          </div>
        </section>

        <section className="band flush" id="how">
          <div className="wrap">
            <h2>How it works</h2>
            <ol className="steps">
              {steps.map((s) => <li key={s.title}>{s.art}<h3>{s.title}</h3><p>{s.text}</p></li>)}
            </ol>
            <div className="answers">
              <div><VerdictIcon kind="loss" size={44} /><p><b>Don’t wipe yet</b>Something seems to exist only on this Mac.</p></div>
              <div><VerdictIcon kind="check" size={44} /><p><b>Almost there</b>Nothing obvious would be lost. Confirm the rest.</p></div>
              <div><VerdictIcon kind="done" size={44} /><p><b>Ready to wipe</b>The list and your own checks are done.</p></div>
            </div>
          </div>
        </section>

        <section className="block band pale" id="security">
          <div className="wrap">
            <div className="sec-top">
              <div>
                <h2>Your files stay on your Mac</h2>
                <p>An app that looks through your files has to earn your trust. So here is exactly what it does.</p>
                <ul className="ticks">
                  <li>No account, tracking or uploads</li>
                  <li>Never changes or deletes your files</li>
                  <li>Never shows or saves your passwords and keys</li>
                </ul>
              </div>
              <LocalOnly />
            </div>
            <div className="sec-grid">
              <div className="glass">
                <h3>What it reads, and why</h3>
                <dl>{reads.map(([icon, what, why]) => <div key={what}><dt><Icon name={icon} />{what}</dt><dd>{why}</dd></div>)}</dl>
              </div>
              <div className="glass">
                <h3>What it saves</h3>
                <p>Only the list of projects and folders you choose to ignore, in its settings on your Mac. Results disappear when you quit.</p>
                <h3>What macOS will ask</h3>
                <p>Access to folders such as Desktop, Documents and Downloads. Full Disk Access is optional, and lets the app read the date of your last Time Machine backup.</p>
              </div>
            </div>
          </div>
        </section>

        <section className="band">
          <div className="wrap limits">
            <div>
              <h2>What it can’t see</h2>
              <p>The app tells you this too, so a clear list never gives you false confidence.</p>
            </div>
            <ul>
              <li><Icon name="apps" size={28} /><b>App data</b>Notes, Mail, browser and game data in your Library folder</li>
              <li><Icon name="people" size={28} /><b>Other places</b>Other user accounts, external drives and most hidden folders</li>
              <li><Icon name="drive" size={28} /><b>The backup itself</b>Whether your backup disk still opens, or a cloud app has finished syncing</li>
              <li><Icon name="cloud" size={28} /><b>Backups it doesn’t know</b>Copies on a USB drive, or services such as Backblaze</li>
            </ul>
          </div>
        </section>

        <section className="band lined" id="questions">
          <div className="wrap limits">
            <h2>Questions</h2>
            <div className="faq">
              {questions.map(([q, a]) => <details key={q}><summary>{q}<Icon name="chevron" size={18} /></summary><p>{a}</p></details>)}
            </div>
          </div>
        </section>

        <section className="block band wall join" id="download">
          <Swipe />
          <div className="glass">
            <h2>Get the free beta</h2>
            <p>macOS will block the app the first time, because it isn’t registered with Apple. You only need to allow it once.</p>
            <DownloadButton />
            <ol className="open-steps">
              <li>Open the downloaded zip, then move Safe to Wipe to your Applications folder.</li>
              <li>Open the app. When macOS says it can’t be verified, close the message. Don’t move the app to the Trash.</li>
              <li>Go to System Settings → Privacy &amp; Security, scroll down and click <b>Open Anyway</b>.</li>
            </ol>
            <p className="fine">Only do this for apps you trust. You can <a href={repoUrl}>read this app’s code</a> or <a href={`${repoUrl}/issues`}>report a problem</a> on GitHub.</p>
          </div>
        </section>
      </main>
      <Footer />
    </>
  );
}
