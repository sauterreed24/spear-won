// The mechanical half of docs/voice.md, over every line in the wine shop.
import * as D from '../js/data.js'; const out = []; const walk = v => { if (typeof v === 'string') out.push(v); else if (v && typeof v === 'object') Object.values(v).forEach(walk); }; walk({ ...D });
const bad = out.filter(t => /[\u2013\u2014;:]|not just|\b(testament|tapestry|delve|crucial|strong|unleash|forge|echo|whisper|journey|legacy|quietly|truly)/i.test(t)); bad.forEach(t => console.log('BAD', t)); console.log(out.filter(t => t.includes(' ')).length, 'lines,', bad.length, 'bad'); process.exit(bad.length ? 1 : 0);
