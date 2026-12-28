import { ImageResponse } from "next/og";
import { markPath } from "@/components/Mark";

export const alt = "Safe to Wipe: is your Mac safe to wipe?";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

export default function Image() {
  return new ImageResponse(
    (
      <div style={{ width: "100%", height: "100%", display: "flex", flexDirection: "column", justifyContent: "center", padding: 90, color: "#1d1d1d", background: "linear-gradient(135deg, #ffffff, #c4c4c4)" }}>
        <svg width="120" height="120" viewBox="0 0 100 100"><path fill="#111" d={markPath} /></svg>
        <div style={{ fontSize: 80, marginTop: 40 }}>Is your Mac safe to wipe?</div>
        <div style={{ fontSize: 36, marginTop: 20, color: "#424242" }}>Check before you sell, return or erase it.</div>
      </div>
    ),
    size,
  );
}
