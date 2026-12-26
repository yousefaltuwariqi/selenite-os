.pragma library
// Moon phase from the Moon's mean elongation plus its largest periodic terms.
// Good to roughly an hour around new and full moon, which is plenty for an icon.
function phase(date) {
    const T = (date.getTime() / 86400000 + 2440587.5 - 2451545.0) / 36525;
    const r = Math.PI / 180;
    const D = 297.8501921 + 445267.1114034 * T;
    const M = 357.5291092 + 35999.0502909 * T;
    const N = 134.9633964 + 477198.8675055 * T;
    let e = D + 6.289 * Math.sin(N * r) - 2.100 * Math.sin(M * r) + 1.274 * Math.sin((2 * D - N) * r)
        + 0.658 * Math.sin(2 * D * r) + 0.214 * Math.sin(2 * N * r) + 0.110 * Math.sin(D * r);
    e = ((e % 360) + 360) % 360;
    return e / 360; // 0 new, .25 first quarter, .5 full, .75 last quarter
}
function illumination(p) { return (1 - Math.cos(p * 2 * Math.PI)) / 2; }
function name(p) {
    const n = ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"];
    const w = 0.022; // about 16 hours either side of the four named moments
    for (let i = 0; i < 4; i++) { const d = Math.abs(((p - i * 0.25 + 0.5) % 1 + 1) % 1 - 0.5); if (d < w) return n[i * 2]; }
    return n[Math.floor(p * 4) * 2 + 1];
}
function frame(p) { return Math.round(p * 30) % 30; }
