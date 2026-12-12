export const fmtInt = (v) => (v == null || Number.isNaN(v) ? '–' : Math.round(v).toLocaleString('en-US'));
export const fmtNum = (v, d = 2) => (v == null || Number.isNaN(v) ? '–' : Number(v).toFixed(d));
export const clean = (v) => (v == null || v === 'NA' || v === '' ? null : v);
export const esc = (s) =>
  String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

export const IUCN = [
  { id: 'CR', label: 'Critically Endangered' },
  { id: 'EN', label: 'Endangered' },
  { id: 'VU', label: 'Vulnerable' },
  { id: 'NT', label: 'Near Threatened' },
  { id: 'LC', label: 'Least Concern' },
  { id: 'DD', label: 'Data Deficient' }
];

// Reference categorical palette (validated, light mode), fixed order
export const SERIES = ['#257de0', '#f47230', '#00b894', '#f2a600', '#ee7fac', '#008a17', '#6a4ce2', '#ec4647'];
export const OTHER = '#9a9a9a';
export const UNASSIGNED = '#d9d9d9';
export const SYMBOLS = [
  'circle', 'rect', 'triangle', 'diamond',
  'path://M4,0H6V4H10V6H6V10H4V6H0V4H4Z', // plus
  'path://M5,0L10,5L5,10L0,5ZM5,3L3,5L5,7L7,5Z', // hollow diamond
  'path://M0,0H10L5,10Z' // inverted triangle
];

// Diverging blue <-> red with neutral gray midpoint, domain [-3, 3]
const DIV_NEG = ['#1757ac', '#338ced', '#84b9f3', '#cce3fd'];
const DIV_POS = ['#fbd3d3', '#f59a9a', '#ec4647', '#b42424'];
export function diverging(v) {
  if (v == null) return 'transparent';
  const t = Math.max(-3, Math.min(3, v));
  if (Math.abs(t) < 0.25) return '#efefef';
  if (t < 0) return DIV_NEG[Math.min(3, Math.floor((t + 3) / 0.75))];
  return DIV_POS[Math.min(3, Math.floor(t / 0.75))];
}
export const divText = (v) => (v != null && Math.abs(v) >= 2.25 ? '#ffffff' : '#191919');

// ---- Palettes from the original Shiny dashboard (ggplot2 / RColorBrewer / viridis) ----
function hexToRgb(h) {
  const n = parseInt(h.slice(1), 16);
  return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
}
function rgbToHex([r, g, b]) {
  return '#' + [r, g, b].map((v) => Math.round(v).toString(16).padStart(2, '0')).join('');
}
// Linear interpolation over evenly spaced anchors, t in [0, 1]
export function ramp(anchors, t) {
  const x = Math.max(0, Math.min(1, t)) * (anchors.length - 1);
  const i = Math.min(anchors.length - 2, Math.floor(x));
  const a = hexToRgb(anchors[i]), b = hexToRgb(anchors[i + 1]);
  const f = x - i;
  return rgbToHex(a.map((v, k) => v + (b[k] - v) * f));
}

const VIRIDIS = ['#440154', '#482878', '#3E4A89', '#31688E', '#26828E', '#1F9E89', '#35B779', '#6DCD59', '#B4DE2C', '#FDE725'];
export const viridis = (n) => (n === 1 ? [VIRIDIS[0]] : Array.from({ length: n }, (_, i) => ramp(VIRIDIS, i / (n - 1))));

const BLUES = {
  3: ['#DEEBF7', '#9ECAE1', '#3182BD'],
  4: ['#EFF3FF', '#BDD7E7', '#6BAED6', '#2171B5'],
  5: ['#EFF3FF', '#BDD7E7', '#6BAED6', '#3182BD', '#08519C'],
  6: ['#EFF3FF', '#C6DBEF', '#9ECAE1', '#6BAED6', '#3182BD', '#08519C'],
  7: ['#EFF3FF', '#C6DBEF', '#9ECAE1', '#6BAED6', '#4292C6', '#2171B5', '#084594'],
  8: ['#F7FBFF', '#DEEBF7', '#C6DBEF', '#9ECAE1', '#6BAED6', '#4292C6', '#2171B5', '#084594'],
  9: ['#F7FBFF', '#DEEBF7', '#C6DBEF', '#9ECAE1', '#6BAED6', '#4292C6', '#2171B5', '#08519C', '#08306B']
};
export const blues = (n) => (n <= 3 ? BLUES[3].slice(0, Math.max(n, 1)) : BLUES[Math.min(n, 9)]);

export const SET2 = ['#66C2A5', '#FC8D62', '#8DA0CB', '#E78AC3', '#A6D854', '#FFD92F', '#E5C494', '#B3B3B3'];
export const DARK2 = ['#1B9E77', '#D95F02'];
export const SCENARIO_COLORS = ['#FDA638', '#459395', '#EB7C69', '#866f85'];
export const NA_GRAY = '#BEBEBE';

// ggplot shapes 21:25 (filled, outlined)
export const SHAPES = ['circle', 'rect', 'diamond', 'triangle', 'path://M0,0H10L5,10Z', 'circle'];

// Thermal risk heatmap: colorRampPalette(rev(brewer.pal(11, "RdBu")[2:10])), range -3..3
const RDBU = ['#2166AC', '#4393C3', '#92C5DE', '#D1E5F0', '#F7F7F7', '#FDDBC7', '#F4A582', '#D6604D', '#B2182B'];
export const rdbu = (v) => (v == null ? 'transparent' : ramp(RDBU, (v + 3) / 6));
