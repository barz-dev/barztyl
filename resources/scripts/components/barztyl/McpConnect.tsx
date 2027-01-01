import { Bot, Copy, ExternalLink } from 'lucide-react';
export default function McpConnect(){
  const url = `${window.location.origin}/api/client/mcp`;
  const copy = () => navigator.clipboard?.writeText(url);
  const ais = [
    ['ChatGPT',`https://chatgpt.com/?connector=add&mcp_url=${encodeURIComponent(url)}`],['Claude',`https://claude.ai/settings/connectors?add=${encodeURIComponent(url)}`],['Gemini','https://gemini.google.com/'],['Muse','https://muse.ai/']
  ] as const;
  return <main className='mx-auto w-full max-w-panel px-4 py-6 sm:px-6'>
    <div className='barztyl-spotlight barztyl-tilt mb-6 border border-border bg-foreground p-6 text-background'>
      <p className='flex items-center gap-2 text-xs font-black uppercase tracking-[.3em]'><Bot size={16}/> Connect MCP</p>
      <h1 className='mt-2 text-4xl font-black'>Control Barztyl with AI<span className='text-blue-500'>_</span></h1>
      <p className='mt-2 text-sm opacity-80'>Hubungkan panel ini ke AI favorit kamu lewat MCP.</p>
    </div>
    <section className='barztyl-reveal border border-border bg-card p-5'>
      <h2 className='font-black uppercase tracking-wider'>Pilih AI</h2>
      <div className='mt-4 grid gap-3 sm:grid-cols-4'>{ais.map(([name,href])=><a key={name} href={href} target='_blank' rel='noreferrer' className='barztyl-magnetic flex items-center justify-between border border-border bg-background px-4 py-3 font-bold no-underline text-foreground'>{name}<ExternalLink size={16}/></a>)}</div>
      <h2 className='mt-8 font-black uppercase tracking-wider'>Manual connector</h2>
      <ol className='mt-3 list-decimal space-y-2 pl-5 text-sm text-muted-foreground'>
        <li>Buka menu <b className='text-foreground'>Add connector / MCP server</b> di AI kamu.</li>
        <li>Pilih transport <b className='text-foreground'>Streamable HTTP</b>.</li>
        <li>Masukkan URL MCP di bawah ini.</li>
        <li>Buat API key di <b className='text-foreground'>Account → API Credentials</b>, lalu pakai sebagai Bearer token.</li>
        <li>Simpan, lalu minta AI: “list my servers” atau “show leaderboard”.</li>
      </ol>
      <div className='mt-4 flex flex-wrap items-center gap-2 border border-border bg-background p-3'>
        <code className='min-w-0 flex-1 break-all text-sm text-blue-500'>{url}</code>
        <button type='button' onClick={copy} className='barztyl-magnetic inline-flex items-center gap-2 bg-foreground px-3 py-2 text-sm font-bold text-background'><Copy size={15}/> Copy</button>
      </div>
    </section>
  </main>;
}
