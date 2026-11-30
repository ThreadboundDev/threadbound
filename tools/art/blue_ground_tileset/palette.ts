import type { RGB } from './img';

/**
 * Blue Biome anchors, from docs/art/blue_biome_palette_and_rendering_rules.md.
 *
 * Terrain stays inside the slate / indigo / void family, the walkable edge carries
 * the cool highlight, and life is the blue-green moss with a restrained leaf accent.
 * Blossom pink is punctuation only. Lantern amber belongs to architecture, not to
 * reusable ground, so this set does not use it.
 */
export const P = {
  ink: [4, 9, 15] as RGB,
  inkDeep: [2, 6, 10] as RGB,
  gap: [7, 16, 25] as RGB,
  gapDeep: [3, 9, 15] as RGB,
  deep: [14, 35, 53] as RGB,
  indigo: [30, 58, 90] as RGB,
  slateDeep: [32, 57, 79] as RGB,
  slate: [61, 99, 128] as RGB,
  slateLight: [86, 129, 159] as RGB,
  slatePale: [113, 160, 187] as RGB,
  coolEdge: [134, 191, 210] as RGB,
  coolPale: [178, 222, 234] as RGB,
  mossDeep: [22, 63, 54] as RGB,
  mossDark: [30, 84, 71] as RGB,
  moss: [47, 136, 120] as RGB,
  leafDark: [38, 98, 66] as RGB,
  leaf: [74, 150, 88] as RGB,
  leafLight: [113, 181, 106] as RGB,
  leafHigh: [151, 206, 126] as RGB,
  leafRim: [10, 26, 20] as RGB,
  blossom: [231, 141, 180] as RGB,
  blossomShade: [176, 92, 126] as RGB,
  blossomPale: [248, 214, 230] as RGB,
};
