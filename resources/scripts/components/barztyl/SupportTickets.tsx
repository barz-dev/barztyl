import { useEffect, useMemo, useState } from 'react';
import { LifeBuoy, Send } from 'lucide-react';
import { useCurrentUser } from '@/api/account/queries';

type Ticket = { id: number; subject: string; status: string; user?: { username: string }; messages: { id: number; body: string; user?: { username: string; root_admin?: boolean } }[] };
const headers = { 'Content-Type': 'application/json', Accept: 'application/json', 'X-Requested-With': 'XMLHttpRequest' };

export default function SupportTickets() {
    const me = useCurrentUser();
    const isAdmin = !!me?.rootAdmin;
    const [tickets, setTickets] = useState<Ticket[]>([]);
    const [selected, setSelected] = useState<number | null>(null);
    const [subject, setSubject] = useState('');
    const [body, setBody] = useState('');
    const [reply, setReply] = useState('');
    const load = () => fetch('/api/client/support-tickets', { headers }).then((r) => r.json()).then((j) => {
        const data = j.data || []; setTickets(data);
        setSelected((cur) => cur && data.some((t: Ticket) => t.id === cur) ? cur : data[0]?.id ?? null);
    }).catch(() => undefined);
    useEffect(() => { load(); const timer = setInterval(load, 10000); return () => clearInterval(timer); }, []);
    const ticket = useMemo(() => tickets.find((t) => t.id === selected), [tickets, selected]);
    const create = async (e: React.FormEvent) => {
        e.preventDefault();
        await fetch('/api/client/support-tickets', { method: 'POST', headers, body: JSON.stringify({ subject, body }) });
        setSubject(''); setBody(''); load();
    };
    const send = async () => {
        if (!ticket || !reply.trim()) return;
        await fetch(`/api/client/support-tickets/${ticket.id}/reply`, { method: 'POST', headers, body: JSON.stringify({ body: reply }) });
        setReply(''); load();
    };
    return <main className='mx-auto w-full max-w-panel px-4 py-6 sm:px-6'>
        <div className='barztyl-card3d mb-6 bg-foreground p-6 text-background'>
            <p className='flex gap-2 text-xs font-black uppercase tracking-[.3em]'><LifeBuoy size={16} /> Support</p>
            <h1 className='mt-2 text-4xl font-black'>{isAdmin ? 'Inbox Ticket_' : 'Ticket Admin_'}</h1>
            <p className='mt-2 text-sm opacity-80'>{isAdmin ? 'Lihat laporan user dan balas di sini.' : 'Lapor ke admin/owner. Riwayat tiketmu tersimpan di bawah.'}</p>
        </div>
        {!isAdmin && <form onSubmit={create} className='barztyl-card3d mb-6 grid gap-3 bg-card p-5'>
            <input required value={subject} onChange={(e) => setSubject(e.target.value)} placeholder='Judul laporan' className='barztyl-input' />
            <textarea required value={body} onChange={(e) => setBody(e.target.value)} placeholder='Jelaskan masalahmu...' rows={4} className='barztyl-input' />
            <button className='barztyl-btn bg-foreground px-4 py-3 font-bold text-background'>Buat Ticket</button>
        </form>}
        <div className='grid gap-4 lg:grid-cols-[320px_1fr]'>
            <aside className='barztyl-card3d bg-card p-3'>
                <h2 className='px-2 py-2 font-black'>{isAdmin ? 'Semua tiket' : 'Riwayat tiketku'}</h2>
                {tickets.length === 0 && <p className='px-2 py-6 text-sm text-muted-foreground'>Belum ada tiket.</p>}
                <div className='flex gap-2 overflow-x-auto lg:flex-col lg:overflow-visible'>
                    {tickets.map((t) => <button key={t.id} type='button' onClick={() => setSelected(t.id)} className={`min-w-56 shrink-0 rounded-2xl border p-3 text-left lg:min-w-0 ${selected === t.id ? 'border-blue-500 bg-blue-500/10' : 'border-border bg-background'}`}>
                        <b className='block truncate'>#{t.id} {t.subject}</b>
                        <span className='text-xs text-muted-foreground'>@{t.user?.username} · {t.status} · {t.messages.length} pesan</span>
                    </button>)}
                </div>
            </aside>
            <section className='barztyl-card3d flex min-h-[480px] flex-col bg-card p-5'>
                {!ticket ? <p className='m-auto text-muted-foreground'>Pilih tiket untuk melihat percakapan.</p> : <>
                    <h2 className='font-black'>#{ticket.id} {ticket.subject} <span className='text-blue-500'>{ticket.status}</span></h2>
                    <p className='text-xs text-muted-foreground'>oleh @{ticket.user?.username}</p>
                    <div className='mt-5 flex-1 space-y-3 overflow-y-auto pr-1'>
                        {ticket.messages.map((m) => {
                            const mine = m.user?.username === me?.username;
                            return <div key={m.id} className={`flex ${mine ? 'justify-end' : 'justify-start'}`}>
                                <div className={`max-w-[82%] rounded-3xl px-4 py-3 text-sm shadow-md ${mine ? 'rounded-br-md bg-blue-600 text-white' : 'rounded-bl-md bg-background'}`}>
                                    <b className='block text-xs opacity-80'>@{m.user?.username}{m.user?.root_admin ? ' · Admin/Owner' : ''}</b>
                                    <span className='whitespace-pre-wrap'>{m.body}</span>
                                </div>
                            </div>;
                        })}
                    </div>
                    <div className='mt-4 flex gap-2'>
                        <input value={reply} onChange={(e) => setReply(e.target.value)} onKeyDown={(e) => e.key === 'Enter' && send()} placeholder={isAdmin ? 'Balas user...' : 'Balas admin...'} className='barztyl-input min-w-0 flex-1' />
                        <button type='button' onClick={send} className='barztyl-btn inline-flex items-center gap-2 bg-blue-600 px-4 font-bold text-white'><Send size={16} /> Kirim</button>
                    </div>
                </>}
            </section>
        </div>
    </main>;
}
