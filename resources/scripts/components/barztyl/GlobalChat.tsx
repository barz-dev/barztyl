import { FormEvent, ReactNode, useEffect, useRef, useState } from 'react';
import { Crown, MessageCircle, Send, Shield, Trash2 } from 'lucide-react';
import http from '@/api/http';
import { getBootstrapSiteSettings } from '@/bootstrap';

interface ChatMessage {
    id: number;
    body: string;
    created_at: string;
    expires_at: string;
    can_delete: boolean;
    author: {
        uuid: string;
        username: string;
        name: string;
        avatar: string | null;
        role: 'owner' | 'admin' | 'user';
        root_admin: boolean;
    };
}

const tokenPattern = /(https?:\/\/[^\s]+|@[A-Za-z0-9_.-]+)/g;

function renderBody(body: string): ReactNode[] {
    return body.split(tokenPattern).map((part, index) => {
        if (/^https?:\/\//.test(part)) {
            return (
                <a key={index} href={part} target='_blank' rel='noreferrer' className='font-semibold text-blue-500 underline decoration-blue-500/40 underline-offset-2 hover:text-blue-400'>
                    {part}
                </a>
            );
        }
        if (/^@[A-Za-z0-9_.-]+$/.test(part)) {
            return <span key={index} className='rounded bg-blue-500/15 px-1 font-bold text-blue-500'>{part}</span>;
        }
        return <span key={index}>{part}</span>;
    });
}

function RoleBadge({ role }: { role: ChatMessage['author']['role'] }) {
    if (role === 'user') return null;
    const owner = role === 'owner';
    return (
        <span className={`inline-flex items-center gap-1 border px-1.5 py-0.5 text-[10px] font-black uppercase tracking-widest ${owner ? 'border-amber-400 bg-amber-400 text-black' : 'border-blue-500 bg-blue-500 text-white'}`}>
            {owner ? <Crown size={11} /> : <Shield size={11} />}
            {owner ? 'Owner' : 'Admin'}
        </span>
    );
}

export default function GlobalChat() {
    const appearance = getBootstrapSiteSettings()?.appearance;
    const [messages, setMessages] = useState<ChatMessage[]>([]);
    const [body, setBody] = useState('');
    const [loading, setLoading] = useState(true);
    const [sending, setSending] = useState(false);
    const [error, setError] = useState('');
    const bottomRef = useRef<HTMLDivElement>(null);

    const load = async () => {
        try {
            const { data } = await http.get('/api/client/global-chat');
            setMessages(data.data ?? []);
            setError('');
        } catch {
            setError('Chat gagal dimuat. Coba refresh.');
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => {
        void load();
        const timer = window.setInterval(() => void load(), 5000);
        return () => window.clearInterval(timer);
    }, []);

    useEffect(() => {
        bottomRef.current?.scrollIntoView({ behavior: 'smooth' });
    }, [messages.length]);

    const submit = async (event: FormEvent) => {
        event.preventDefault();
        const text = body.trim();
        if (!text || sending) return;
        setSending(true);
        try {
            const { data } = await http.post('/api/client/global-chat', { body: text });
            setMessages((current) => [...current, data.data]);
            setBody('');
        } catch {
            setError('Pesan gagal terkirim.');
        } finally {
            setSending(false);
        }
    };

    const remove = async (id: number) => {
        await http.delete(`/api/client/global-chat/${id}`);
        setMessages((current) => current.filter((message) => message.id !== id));
    };

    return (
        <main className='mx-auto w-full max-w-panel px-4 py-6 sm:px-6'>
            <section className='barztyl-spotlight barztyl-reveal overflow-hidden rounded-[32px] border border-border bg-card shadow-[0_32px_70px_rgba(0,0,0,.28),0_7px_0_rgba(0,0,0,.14)]'>
                <header className='relative overflow-hidden border-b border-border px-5 py-8 sm:px-8' style={appearance?.hero_image_url ? { backgroundImage: `linear-gradient(90deg, rgba(10,10,10,.82), rgba(10,10,10,.28)), url(${appearance.hero_image_url})`, backgroundSize: 'cover', backgroundPosition: 'center' } : undefined}>
                    <p className='text-[11px] font-black uppercase tracking-[.35em] text-blue-400'>Barztyl Community</p>
                    <h1 className='mt-2 flex items-center gap-3 text-3xl font-black uppercase tracking-tight text-white sm:text-5xl'><MessageCircle /> Global Chat</h1>
                    <p className='mt-2 max-w-2xl text-sm text-white/75'>Satu grup untuk semua user. Tag pakai @username, link otomatis biru, pesan hilang setelah 12 jam.</p>
                </header>
                <div className='h-[58vh] space-y-4 overflow-y-auto px-4 py-5 sm:px-6'>
                    {loading && <p className='text-center text-sm text-muted-foreground'>Loading chat…</p>}
                    {!loading && messages.length === 0 && <p className='text-center text-sm text-muted-foreground'>Belum ada pesan. Gas mulai obrolan.</p>}
                    {messages.map((message) => (
                        <article key={message.id} className='group flex gap-3'>
                            {message.author.avatar ? <img src={message.author.avatar} alt='' className='h-10 w-10 shrink-0 rounded-full border border-border object-cover' /> : <div className='flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-foreground font-black text-background'>{message.author.username.slice(0, 1).toUpperCase()}</div>}
                            <div className='min-w-0 flex-1 rounded-[26px] rounded-tl-md border border-border bg-background/70 px-4 py-3 shadow-[0_16px_34px_rgba(0,0,0,.18),0_3px_0_rgba(0,0,0,.1),inset_0_1px_0_rgba(255,255,255,.12)]'>
                                <div className='flex flex-wrap items-center gap-2'>
                                    <strong>{message.author.name || message.author.username}</strong>
                                    <span className='text-xs text-muted-foreground'>@{message.author.username}</span>
                                    <RoleBadge role={message.author.role} />
                                    <time className='ml-auto text-[11px] uppercase tracking-wider text-muted-foreground'>{new Date(message.created_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}</time>
                                    {message.can_delete && <button type='button' aria-label='Delete message' onClick={() => void remove(message.id)} className='opacity-0 transition group-hover:opacity-100'><Trash2 size={15} /></button>}
                                </div>
                                <p className='mt-1 whitespace-pre-wrap break-words text-sm leading-6'>{renderBody(message.body)}</p>
                            </div>
                        </article>
                    ))}
                    <div ref={bottomRef} />
                </div>
                {error && <p className='border-t border-border px-5 py-2 text-sm text-red-500'>{error}</p>}
                <form onSubmit={submit} className='flex gap-2 border-t border-border bg-background/80 p-3 sm:p-4'>
                    <input value={body} onChange={(event) => setBody(event.target.value)} maxLength={1000} placeholder='Tulis pesan… tag @username atau paste link' className='min-w-0 flex-1 rounded-full border border-border bg-card px-5 py-3 shadow-[inset_0_2px_8px_rgba(0,0,0,.14),0_10px_24px_rgba(0,0,0,.16)] outline-none focus:border-blue-500' />
                    <button type='submit' disabled={sending || !body.trim()} className='barztyl-magnetic inline-flex items-center gap-2 rounded-full bg-foreground px-4 shadow-[0_14px_30px_rgba(0,0,0,.24)] font-black uppercase tracking-wider text-background disabled:opacity-40 sm:px-6'><Send size={17} /><span className='hidden sm:inline'>Send</span></button>
                </form>
            </section>
        </main>
    );
}
