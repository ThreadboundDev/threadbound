/**
 * The painted room the concept board is built from, as data.
 *
 * It lives here rather than inside `reclaimed_board.ts` so the verifier can check the shape
 * the board claims to show: one connected platform, one enclosed hole through it, a separate
 * floating ledge, and one block that is genuinely on its own. The board once described a room
 * that its own grid did not draw, and nothing caught it because the layout was only ever
 * data inside a renderer.
 *
 * Rows are y, columns are x, `true` is floor.
 */
export const ROOM: boolean[][] = [
  [false, true, true, false, false, false, true],   // floating two-tile ledge, and a lone block
  [false, false, false, false, false, false, false],
  [false, true, true, true, true, true, false],     // the platform
  [false, true, false, true, true, true, false],    // ...with one tile missing in the middle
  [false, true, true, true, true, true, false],
];

export const ROOM_W = ROOM[0].length;
export const ROOM_H = ROOM.length;

export const solid = (x: number, y: number) =>
  x >= 0 && y >= 0 && x < ROOM_W && y < ROOM_H ? ROOM[y][x] : false;

/** The canonical mask for the tile at x,y, from its four neighbours and four diagonals. */
export function roomMask(x: number, y: number): number {
  let bits = 0;
  if (solid(x, y - 1)) bits |= 1;
  if (solid(x + 1, y)) bits |= 2;
  if (solid(x, y + 1)) bits |= 4;
  if (solid(x - 1, y)) bits |= 8;
  if (solid(x + 1, y - 1)) bits |= 16;
  if (solid(x + 1, y + 1)) bits |= 32;
  if (solid(x - 1, y + 1)) bits |= 64;
  if (solid(x - 1, y - 1)) bits |= 128;
  return bits;
}

/** What the layout actually is, so the claims about it can be checked rather than written. */
export function describe() {
  const seen = new Set<string>();
  const components: number[] = [];
  let tiles = 0, isolated = 0, holes = 0;
  for (let y = 0; y < ROOM_H; y++) for (let x = 0; x < ROOM_W; x++) {
    if (!solid(x, y)) continue;
    tiles++;
    const neighbours = (solid(x - 1, y) ? 1 : 0) + (solid(x + 1, y) ? 1 : 0) +
      (solid(x, y - 1) ? 1 : 0) + (solid(x, y + 1) ? 1 : 0);
    if (neighbours === 0) isolated++;
  }
  for (let y = 0; y < ROOM_H; y++) for (let x = 0; x < ROOM_W; x++) {
    if (!solid(x, y) || seen.has(`${x},${y}`)) continue;
    let n = 0;
    const q: [number, number][] = [[x, y]];
    seen.add(`${x},${y}`);
    while (q.length) {
      const [cx, cy] = q.pop()!;
      n++;
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]] as [number, number][]) {
        const k = `${cx + dx},${cy + dy}`;
        if (!solid(cx + dx, cy + dy) || seen.has(k)) continue;
        seen.add(k);
        q.push([cx + dx, cy + dy]);
      }
    }
    components.push(n);
  }
  for (let y = 1; y < ROOM_H - 1; y++) for (let x = 1; x < ROOM_W - 1; x++) {
    if (solid(x, y)) continue;
    const walled = !solid(x - 1, y) || !solid(x + 1, y) ? false : true;
    if (walled && solid(x, y - 1) && solid(x, y + 1)) holes++;
  }
  components.sort((a, b) => b - a);
  return { tiles, largest: components[0] ?? 0, components: components.length, isolated, holes };
}
