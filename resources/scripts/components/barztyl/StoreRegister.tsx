import { useEffect, useState } from 'react';
import { ShoppingBag } from 'lucide-react';
type Plan={label:string;memory:number;price:number;days:number};
export default function StoreRegister(){
 const [plans,setPlans]=useState<Record<string,Plan>>({}); const [form,setForm]=useState({username:'',email:'',server_name:'',password:'',plan:'trial'}); const [order,setOrder]=useState<any>(null); const [error,setError]=useState('');
 useEffect(()=>{fetch('/api/client/store/config').then(r=>r.json()).then(j=>setPlans(j.data?.plans||{})).catch(()=>{});},[]);
 useEffect(()=>{if(!order||order.status!=='pending')return;const t=setInterval(()=>fetch(`/api/client/store/orders/${order.id}`).then(r=>r.json()).then(j=>setOrder(j.data)),15000);return()=>clearInterval(t);},[order]);
 const submit=async(e:React.FormEvent)=>{e.preventDefault();setError('');const r=await fetch('/api/client/store/orders',{method:'POST',headers:{'Content-Type':'application/json',Accept:'application/json'},body:JSON.stringify(form)});const j=await r.json();if(!r.ok){setError(j.message||'Gagal membuat order');return;}setOrder(j.data);};
 return <main className='mx-auto w-full max-w-panel px-4 py-6 sm:px-6'>
  <div className='mb-6 border border-border bg-foreground p-6 text-background'><p className='flex gap-2 text-xs font-black uppercase tracking-[.3em]'><ShoppingBag size={16}/> Barz Host Store</p><h1 className='mt-2 text-4xl font-black'>Buat Akun_</h1><p className='mt-2 text-sm opacity-80'>Trial 3GB 7 hari, atau premium per 30 hari. Email wajib Gmail asli untuk OTP.</p></div>
  {error&&<p className='mb-4 border border-red-500 bg-red-500/10 p-3 text-sm'>{error}</p>}
  {!order?<form onSubmit={submit} className='grid gap-3 border border-border bg-card p-5 md:grid-cols-2'>
   {(['username','email','server_name','password'] as const).map(k=><label key={k} className='text-sm font-bold capitalize'>{k.replace('_',' ')}<input required type={k==='password'?'password':k==='email'?'email':'text'} value={form[k]} onChange={e=>setForm({...form,[k]:e.target.value})} placeholder={k==='email'?'nama@gmail.com':k} className='mt-1 w-full border border-border bg-background px-3 py-2 font-normal'/></label>)}
   <label className='text-sm font-bold'>Paket<select value={form.plan} onChange={e=>setForm({...form,plan:e.target.value})} className='mt-1 w-full border border-border bg-background px-3 py-2'>{Object.entries(plans).map(([id,p])=><option key={id} value={id}>{p.label} — {p.price?`Rp${p.price.toLocaleString('id-ID')}`:'Gratis'}</option>)}</select></label>
   <button className='barztyl-magnetic bg-foreground px-4 py-3 font-black text-background md:col-span-2'>Create / Beli Server</button>
  </form>:<section className='border border-border bg-card p-6 text-center'>
   <h2 className='text-2xl font-black'>{order.status==='paid'?'Transaksi Sukses':'Scan QRIS untuk Bayar'}</h2>
   <p className='mt-2 text-sm text-muted-foreground'>Order {order.reference} · {order.plan} · Rp{Number(order.amount).toLocaleString('id-ID')} · status {order.status}</p>
   {order.qr_url&&order.status==='pending'&&<img src={order.qr_url} alt='QRIS' className='mx-auto mt-5 h-72 w-72 bg-white p-3'/>}
   {order.status==='pending'&&<p className='mt-3 text-sm'>QRIS berlaku 15 menit. Status dicek otomatis tiap 15 detik.</p>}
   {order.status==='paid'&&<div className='mx-auto mt-5 max-w-md border border-border bg-background p-4 text-left text-sm'><p>Email: {order.email}</p><p>Username: {order.username}</p><p>Server: {order.server_name}</p><p>Expired: {order.server_expires_at}</p><a href='/auth/login' className='mt-4 inline-block bg-foreground px-4 py-2 font-bold text-background no-underline'>Login Sekarang</a></div>}
  </section>}
 </main>;
}
