import { downloadUrl } from "@/lib/site";

export default function DownloadButton() {
  return <a className="btn" href={downloadUrl} download>Download for Mac</a>;
}
