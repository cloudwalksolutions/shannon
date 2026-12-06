import { ImageResponse } from "next/og";
import { site } from "@/lib/site";

export const dynamic = "force-static";

export function GET() {
  return new ImageResponse(
    (
      <div
        style={{
          width: "100%",
          height: "100%",
          display: "flex",
          flexDirection: "column",
          justifyContent: "center",
          padding: 96,
          background: "#050505",
          color: "#ffffff",
        }}
      >
        <div style={{ display: "flex", alignItems: "center", gap: 28 }}>
          <svg width="96" height="96" viewBox="0 0 24 24" fill="none">
            <rect x="5" y="3" width="2" height="8" fill="#ffffff" />
            <rect x="15" y="4" width="4" height="6" rx="2" stroke="#ffffff" strokeWidth="2" />
            <rect x="4" y="14" width="4" height="6" rx="2" stroke="#ffffff" strokeWidth="2" />
            <rect x="16" y="13" width="2" height="8" fill="#ffffff" />
          </svg>
          <div style={{ fontSize: 104, fontWeight: 600, letterSpacing: -3 }}>{site.name}</div>
        </div>
        <div style={{ marginTop: 40, fontSize: 46, color: "#a3a3a3" }}>{site.tagline}</div>
        <div style={{ marginTop: 56, fontSize: 28, color: "#7a7a7a" }}>shannon.money</div>
      </div>
    ),
    { width: 1200, height: 630 },
  );
}
