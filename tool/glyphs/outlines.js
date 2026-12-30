// node outlines.js glyphs.json: asks Verovio for the outlines of the signs the app draws itself.
const fs=require('fs');const verovio=require('../../assets/verovio/verovio-toolkit-wasm.js');
const go=()=>{const tk=new verovio.toolkit();tk.setOptions({scale:100,adjustPageHeight:true});
const abc=`X:1\nM:4/4\nL:1/8\nK:C\n[K:clef=treble]^c _d =c B/2c/2 | [K:clef=bass] C, B,,/2A,,/2 z ^^c __d d/2 | [K:clef=treble] C/2 z C z B/2 z | c8 | c4 c4|]`;
tk.setOptions({inputFrom:'abc'});tk.loadData(abc);let s=tk.renderToSVG(1);tk.loadData('X:1\nL:1/4\nK:C clef=bass\nC,|]');s+=tk.renderToSVG(1);
const out={};for(const m of s.matchAll(/<(?:symbol|g) id="(E[0-9A-F]{3})[^"]*"[^>]*>\s*<path[^>]*?d="([^"]+)"/g))out[m[1]]=m[2];
console.log(Object.keys(out).join(' '));fs.writeFileSync(process.argv[2],JSON.stringify(out,null,1));console.log((s.match(/<(symbol|g) id="E[^>]*>[^>]*>/)||[])[0])};
if(verovio.module&&verovio.module.calledRun)go();else verovio.module.onRuntimeInitialized=go;
