// Stand-in for claude.use('db') so the work board page runs from a file: in memory, live snapshots,
// clock fixed at 2026-12-15 11:20 UTC. window.__DATA holds the fixture; window.__writes logs each write.
(()=>{const T=Date.parse('2026-12-15T11:20:00Z'),RD=Date;
window.Date=class extends RD{constructor(...a){a.length?super(...a):super(T)}static now(){return T}};
const D=JSON.parse(JSON.stringify(window.__DATA)),subs={},writes=[];
const col=n=>(D[n]=D[n]||[]);
const snap=n=>({docs:col(n).map(d=>{const {id,...r}=d;return {id,data:()=>r}})});
const fire=n=>(subs[n]||[]).forEach(f=>f(snap(n)));
const doc=p=>{const [n,id]=p.split('/');return{
 get:async()=>{const d=col(n).find(x=>x.id===id);return{exists:!!d,data:()=>{const {id:_,...r}=d||{};return r}}},
 set:async v=>{writes.push('set '+p);const a=col(n),i=a.findIndex(x=>x.id===id);const o={id,...v};if(i<0)a.push(o);else a[i]=o;fire(n)},
 update:async v=>{writes.push('update '+p);const d=col(n).find(x=>x.id===id);if(!d)throw new Error('no doc '+p);Object.assign(d,v);fire(n)}}};
window.__writes=writes;window.__D=D;
window.claude={use:async()=>({collection:n=>({onSnapshot:f=>{(subs[n]=subs[n]||[]).push(f);setTimeout(()=>f(snap(n)),0);return()=>{}}}),doc})};})();
