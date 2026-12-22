#!/bin/sh
# Build dist/old/index.html and dist/test.html, then syntax-check every inline script.
cd "$(dirname "$0")/.." && python3 build.py | tail -1 && node -e "
const fs=require('fs'); for (const f of ['dist/test.html','dist/old/index.html']) { const h=fs.readFileSync(f,'utf8'); const m=[...h.matchAll(/<script>([\s\S]*?)<\/script>/g)]; m.forEach((x,i)=>{ try{ new Function(x[1]); }catch(e){console.log('SYNTAX',f,i,e.message); process.exitCode=1;} }); }"
