// Run the generated report with a minimal DOM and a known leap-year fixture.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdirSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join,resolve} from 'node:path';
import {runInNewContext} from 'node:vm';

const home = mkdtempSync(join(tmpdir(), 'keyboard-wrapped-'));
const data = join(home,'Library/Application Support/Keyboard Wrapped');
function save(date, counts) {
  const bytes = Buffer.alloc(1024);
  for (const [key, count] of Object.entries(counts))
    bytes.writeBigUInt64LE(BigInt(count), key * 8);
  writeFileSync(join(data,date+'.bin'),bytes);
}
function element() {
  return {
    style:{}, children:[], innerHTML:'',
    append(child){ this.children.push(child); },
    insertAdjacentHTML(_,html){ this.innerHTML+=html; },
    setAttribute(){}
  };
}
try {
  mkdirSync(data,{recursive:true});
  save(20240229,{53:10,55:11,54:1,58:5,61:2,59:3,62:1,49:967});
  save(20241231,{0:100});
  execFileSync(resolve('target/release/keyboard-wrapped'),['report','2024','2'],
    {cwd:home,env:{HOME:home}});
  const html=readFileSync(join(home,'keyboard-wrapped-2024.html'),'utf8');
  const nodes={};
  const document={createElement:element,getElementById:id=>nodes[id]??=element()};
  const context={document};
  runInNewContext(html.split('<script>')[1].split('</script>')[0],context);
  assert.equal(context.heatColor(0),'rgb(46,180,255)');
  assert.equal(context.heatColor(0.5),'rgb(151,131,140)');
  assert.equal(context.heatColor(0.51),'rgb(153,130,137)');
  assert.equal(context.heatColor(1),'rgb(255,81,24)');
  for(const legend of [nodes.keyLegend,nodes.dayLegend])
    assert.match(legend.innerHTML,/linear-gradient/);
  assert.equal(context.cell('Quarter',25,100,'keyInfo').style.background,context.heatColor(0.5));
  assert.equal(nodes.calendar.children.at(-1).style.background,context.heatColor(Math.sqrt(100/1000)));
  assert.equal(nodes.board.children[0].children[0].style.background,context.heatColor(Math.sqrt(10/967)));
  assert.equal(nodes.total.textContent,'1,100');
  assert.equal(nodes.peak.textContent,'Thursday, February 29');
  assert.equal(nodes.peakCount.textContent,'1,000');
  assert.equal(nodes.distance.textContent,'2.2 m');
  assert.equal(nodes.esc.textContent,'10');
  assert.match(nodes.mods.innerHTML,/Command.*>12<.*Option.*>7<.*Control.*>4</);
  assert.match(nodes.hands.innerHTML,/Left.*>129<.*Right.*>4<.*Excluded.*>967</);
  assert.equal(nodes.calendar.children.filter(c=>c.title).length,366);
  assert.equal(nodes.calendar.children.at(-1).title,'Tuesday, December 31 · 100');
  assert.equal(nodes.board.children[0].children[0].title,'Esc · 10');
  console.log('Report fixture passed');
} finally {
  rmSync(home,{recursive:true});
}
