import { readFileSync } from "fs";

const P = "../../../Src/Environment/World/Chamber Of The First Weave.tscn";
const text = readFileSync(P, "utf8");
const blocks = text.split(/\r?\n\[node /).slice(1);

type Cell = { x: number; y: number; f: number[] };

function decode(buf: Buffer): Cell[] | null {
  for (const off of [2, 0, 1, 4]) {
    for (const stride of [12, 14, 16]) {
      if ((buf.length - off) % stride !== 0) continue;
      const n = (buf.length - off) / stride;
      if (n < 1 || n > 20000) continue;
      const cells: Cell[] = [];
      let ok = true;
      for (let i = 0; i < n; i++) {
        const o = off + i * stride;
        const f: number[] = [];
        for (let k = 0; k + 1 < stride; k += 2) f.push(buf.readInt16LE(o + k));
        cells.push({ x: f[0], y: f[1], f });
        if (Math.abs(f[0]) > 400 || Math.abs(f[1]) > 400) ok = false;
      }
      if (ok) return cells;
    }
  }
  return null;
}

for (const b of blocks) {
  const head = b.split(/\r?\n/)[0];
  const name = head.match(/name="([^"]+)"/)?.[1];
  const type = head.match(/type="([^"]+)"/)?.[1];
  const data = b.match(/tile_map_data = PackedByteArray\("([^"]*)"\)/)?.[1];
  if (!name || type !== "TileMapLayer" || !data) continue;
  const buf = Buffer.from(data, "base64");
  const cells = decode(buf);
  console.log(`\n=== ${name}: ${buf.length} bytes -> ${cells?.length ?? "?"} cells`);
  if (!cells) continue;

  // field census: which fields look like atlas coords (0..3, 0..5)?
  const nf = cells[0].f.length;
  for (let k = 2; k < nf; k++) {
    const vals = new Set(cells.map((c) => c.f[k]));
    const sorted = [...vals].sort((a, b) => a - b);
    console.log(`  field${k}: ${sorted.length} values ${sorted.slice(0, 12).join(",")}${sorted.length > 12 ? "…" : ""}`);
  }
  const ext = [1e9, -1e9, 1e9, -1e9];
  for (const c of cells) {
    ext[0] = Math.min(ext[0], c.x); ext[1] = Math.max(ext[1], c.x);
    ext[2] = Math.min(ext[2], c.y); ext[3] = Math.max(ext[3], c.y);
  }
  console.log(`  extent x ${ext[0]}..${ext[1]}  y ${ext[2]}..${ext[3]}`);
}
