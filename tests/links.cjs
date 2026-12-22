const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname,'..');
const collect = dir => fs.readdirSync(dir,{withFileTypes:true})
  .filter(e=>!['.git','node_modules'].includes(e.name))
  .flatMap(e=>e.isDirectory()?collect(path.join(dir,e.name)):[path.join(dir,e.name)]);
const files = collect(root);
const tracked = new Set(files);
let checks=0;
for (const filename of files){
  const ext=path.extname(filename);
  if(!['.md','.html','.css'].includes(ext))continue;
  const data=fs.readFileSync(filename,'utf8');
  const rx=ext==='.md'?/\]\(([^)]+)\)/g:ext==='.html'?/(?:href|src)=["']([^"']+)["']/g:/url\(['"]?([^"')]+)['"]?\)/g;
  for (const [,ref] of data.matchAll(rx)){
    if (/^(https:|#)/.test(ref))continue;
    const target=path.resolve(path.dirname(filename),ref.split('#')[0]);
    assert(tracked.has(target)||files.some(f=>f.startsWith(target+path.sep)),filename+' -> '+ref);
    checks++;
  }
}
const avatar=fs.readFileSync(path.join(root,'docs/gallery/avatar.png'));
assert.equal(avatar.readUInt32BE(16),400);
assert.equal(avatar.readUInt32BE(20),400);
console.log('PASS · '+checks+' local references and 400 × 400 avatar');
