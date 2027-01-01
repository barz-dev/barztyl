import { useEffect, useState } from 'react';
import { LifeBuoy } from 'lucide-react';
type Ticket={id:number;subject:string;status:string;user?:{username:string};messages:{id:number;body:string;user?:{username:string;root_admin?:boolean}}[]};
const headers={'Content-Type':'application/json',Accept:'application/json','X-Requested-With':'XMLHttpRequest'};
export default function SupportTickets(){
 const [tickets,setTickets]=useState<Ticket[]>([]); const [subject,setSubject]=useState(''); const [body,setBody]=useState(''); const [reply,setReply]=useState<Record<number,string>>({});
 const load=()=>fetch('/api/client/support-tickets',{headers}).then(r=>r.json()).then(j=>setTickets(j.data||[]));
 useEffect(()=>{load();},[]);
 const create=async(e:React.FormEvent)=>{e.preventDefault();await fetch('/api/client/support-tickets',{method:'POST',headers,body:JSON.stringify({subject,body})});setSubject('');setBody('');load();};
 const send=async(id:number)=>{await fetch(`/api/client/support-tickets/${id}/reply`,{method:'POST',headers,body:JSON.stringify({body:reply[id]})});load();};
 return <main className='mx-auto w-full max-w-panel px-4 py-6 sm:px-6'>
  <div className='mb-6 border border-border bg-foreground p-6 text-background'><p className='flex gap-2 text-xs font-black uppercase tracking-[.3em]'><LifeBuoy size={16}/> Support</p><h1 className='mt-2 text-4xl font-black'>Ticket Admin_</h1><p className='mt-2 text-sm opacity-80'>Lapor ke admin/owner. Owner adalah akun pertama (ID 1).</p></div>
  <form onSubmit={create} className='mb-6 grid gap-3 border border-border bg-card p-5'><input required value={subject} onChange={e=>setSubject(e.target.value)} placeholder='Judul laporan' className='border border-border bg-background px-3 py-2'/><textarea required value={body} onChange={e=>setBody(e.target.value)} placeholder='Jelaskan masalahmu...' rows={4} className='border border-border bg-background px-3 py-2'/><button className='barztyl-magnetic bg-foreground px-4 py-2 font-bold text-background'>Buat Ticket</button></form>
  <div className='space-y-4'>{tickets.map(t=><section key={t.id} className='border border-border bg-card p-5'><h2 className='font-black'>#{t.id} {t.subject} <span className='text-blue-500'>{t.status}</span></h2><p className='text-xs text-muted-foreground'>oleh @{t.user?.username}</p><div className='mt-3 space-y-2'>{t.messages.map(m=><p key={m.id} className='border border-border bg-background p-3 text-sm'><b>@{m.user?.username}{m.user?.root_admin?' · Admin':''}</b><br/>{m.body}</p>)}</div><div className='mt-3 flex gap-2'><input value={reply[t.id]||''} onChange={e=>setReply({...reply,[t.id]:e.target.value})} placeholder='Balas...' className='min-w-0 flex-1 border border-border bg-background px-3 py-2'/><button onClick={()=>send(t.id)} className='bg-foreground px-4 font-bold text-background'>Kirim</button></div></section>)}</div>
 </main>;
}
