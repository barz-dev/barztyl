import { Bot, Copy, ExternalLink } from 'lucide-react';
export default function McpConnect(){
  const url = `${window.location.origin}/mcp`;
  const copy = () => navigator.clipboard?.writeText(url);
  const ais = [
    { name: 'ChatGPT', href: 'https://chatgpt.com/plugins', logo: '/images/ai/chatgpt.svg', note: 'Add custom MCP server' },
    { name: 'Claude', href: 'https://claude.ai/customize/connectors', logo: '/images/ai/claude.svg', note: 'Add custom connector' },
  ] as const;
  return <main className='mx-auto w-full max-w-panel px-4 py-6 sm:px-6'>
    <div className='barztyl-spotlight barztyl-tilt mb-6 border border-border bg-foreground p-6 text-background'>
      <p className='flex items-center gap-2 text-xs font-black uppercase tracking-[.3em]'><Bot size={16}/> Connect MCP</p>
      <h1 className='mt-2 text-4xl font-black'>Control Barztyl with AI<span className='text-blue-500'>_</span></h1>
      <p className='mt-2 text-sm opacity-80'>Hanya AI yang mendukung custom MCP connector: ChatGPT dan Claude.</p>
    </div>
    <section className='barztyl-reveal border border-border bg-card p-5'>
      <h2 className='font-black uppercase tracking-wider'>Pilih AI</h2>
      <div className='mt-4 grid gap-3 sm:grid-cols-2'>{ais.map((ai)=><a key={ai.name} href={ai.href} target='_blank' rel='noreferrer' className='barztyl-magnetic barztyl-card3d flex items-center gap-4 bg-background px-5 py-4 font-bold no-underline text-foreground'><img src={ai.logo} alt={`${ai.name} logo`} className='h-12 w-12 rounded-2xl bg-white p-1 shadow-md' /><span className='flex-1'>{ai.name}<small className='block font-normal text-muted-foreground'>{ai.note}</small></span><ExternalLink size={16}/></a>)}</div>
      <h2 className='mt-8 font-black uppercase tracking-wider'>Manual connector</h2>
      <ol className='mt-3 list-decimal space-y-2 pl-5 text-sm text-muted-foreground'>
        <li>Buka menu <b className='text-foreground'>Add connector / MCP server</b> di AI kamu.</li>
        <li>Pilih transport <b className='text-foreground'>Streamable HTTP</b>.</li>
        <li>Masukkan URL MCP di bawah ini.</li>
        <li>Pilih <b className='text-foreground'>OAuth</b>. Kamu akan diarahkan ke panel ini, klik <b className='text-foreground'>Allow Access</b>, lalu otomatis kembali ke AI.</li>
        <li>Simpan, lalu minta AI: “list my servers” atau “show leaderboard”.</li>
      </ol>
      <div className='mt-4 flex flex-wrap items-center gap-2 border border-border bg-background p-3'>
        <code className='min-w-0 flex-1 break-all text-sm text-blue-500'>{url}</code>
        <button type='button' onClick={copy} className='barztyl-magnetic inline-flex items-center gap-2 bg-foreground px-3 py-2 text-sm font-bold text-background'><Copy size={15}/> Copy</button>
      </div>
    </section>
  </main>;
}
