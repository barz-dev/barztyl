import { useEffect, useState } from 'react';
import { Trophy, Cpu, MemoryStick, HardDrive } from 'lucide-react';
type Row = { id:number; name:string; owner?:string; memory:number; cpu:number; disk:number };
type Data = { ram:Row[]; cpu:Row[]; disk:Row[] };
const fmtMb = (v:number) => v >= 1024 ? `${(v/1024).toFixed(v%1024?1:0)}GB / ${v}MB` : `${v}MB`;
function Board({ title, icon, rows, value }: { title:string; icon:React.ReactNode; rows:Row[]; value:(r:Row)=>string }) {
  return <section className='barztyl-spotlight barztyl-reveal border border-border bg-card p-5'>
    <h2 className='mb-4 flex items-center gap-2 text-lg font-black uppercase tracking-wider'>{icon}{title}</h2>
    <ol className='space-y-2'>{rows.slice(0,100).map((r,i)=><li key={r.id} className='flex items-center justify-between gap-3 border border-border bg-background px-3 py-2 text-sm'>
      <span className='min-w-0 truncate'><b className={i<3?'text-amber-500':''}>#{i+1}</b> {r.name} <span className='text-muted-foreground'>@{r.owner||'unknown'}</span></span>
      <b className='shrink-0 text-blue-500'>{value(r)}</b></li>)}
      {!rows.length && <li className='text-sm text-muted-foreground'>Belum ada server.</li>}</ol>
  </section>;
}
export default function Leaderboard(){
  const [data,setData]=useState<Data>({ram:[],cpu:[],disk:[]});
  useEffect(()=>{fetch('/api/client/leaderboard',{headers:{Accept:'application/json'}}).then(r=>r.json()).then(j=>setData(j.data)).catch(()=>{});},[]);
  return <main className='mx-auto w-full max-w-panel px-4 py-6 sm:px-6'>
    <div className='barztyl-spotlight barztyl-tilt mb-6 border border-border bg-foreground p-6 text-background'>
      <p className='flex items-center gap-2 text-xs font-black uppercase tracking-[.3em]'><Trophy size={16}/> Barztyl Trophy</p>
      <h1 className='mt-2 text-4xl font-black'>Top Server<span className='text-blue-500'>_</span></h1>
      <p className='mt-2 text-sm opacity-80'>Peringkat 1–100 berdasarkan alokasi RAM, CPU, dan disk.</p>
    </div>
    <div className='grid gap-4 lg:grid-cols-3'>
      <Board title='Top RAM' icon={<MemoryStick size={18}/>} rows={data.ram} value={r=>fmtMb(r.memory)}/>
      <Board title='Top CPU' icon={<Cpu size={18}/>} rows={data.cpu} value={r=>`${r.cpu}%`}/>
      <Board title='Top Disk' icon={<HardDrive size={18}/>} rows={data.disk} value={r=>fmtMb(r.disk)}/>
    </div>
  </main>;
}
