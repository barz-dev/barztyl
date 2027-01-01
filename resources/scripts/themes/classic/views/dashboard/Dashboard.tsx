import { MessageCircle, Server } from 'lucide-react';
import { PageContentBlock, PanelLink } from '@/sdk';
import { View, type ViewProps } from '@/sdk/theme';
import { getBootstrapSiteSettings } from '@/bootstrap';
import PageStatus from '../shared/PageStatus';

export default function Dashboard({ model, className }: ViewProps<'page.dashboard'>) {
    const site = getBootstrapSiteSettings();
    const appearance = site?.appearance;
    const name = site?.name ?? 'Barztyl';
    const hero = appearance?.hero_image_url || appearance?.background_url;
    return (
        <PageStatus model={model} className={className}>
            <PageContentBlock title='Dashboard' className={className}>
                <section className='barztyl-spotlight barztyl-tilt barztyl-reveal relative mb-6 overflow-hidden rounded-[32px] border border-border bg-card shadow-[0_32px_70px_rgba(0,0,0,.28),0_7px_0_rgba(0,0,0,.14)]' style={hero ? { backgroundImage: `linear-gradient(90deg, rgba(8,8,8,.82), rgba(8,8,8,.38) 62%, rgba(8,8,8,.08)), url(${hero})`, backgroundSize: 'cover', backgroundPosition: 'center' } : undefined}>
                    <div className='relative max-w-3xl px-6 py-10 text-white sm:px-10 sm:py-14'>
                        <p className='text-[11px] font-black uppercase tracking-[.38em] text-blue-300'>{name} / The Archive</p>
                        <h1 className='mt-3 text-4xl font-black uppercase leading-none tracking-tight sm:text-6xl'>{appearance?.welcome_title || `Welcome to ${name}`}<span className='text-blue-400'>_</span></h1>
                        <p className='mt-4 max-w-xl text-sm leading-6 text-white/75 sm:text-base'>{appearance?.welcome_text}</p>
                        {appearance?.announcement && <p className='mt-5 rounded-3xl border-l-4 border-blue-500 bg-black/45 px-4 py-3 shadow-2xl text-sm font-semibold'>{appearance.announcement}</p>}
                        <div className='mt-7 flex flex-wrap gap-3'>
                            <PanelLink destination={{ to: '/chat' }} className='barztyl-magnetic inline-flex items-center gap-2 bg-white px-5 py-3 text-xs font-black uppercase tracking-widest text-black no-underline hover:bg-blue-500 hover:text-white'><MessageCircle size={16} /> Global Chat</PanelLink>
                            <a href='#servers' className='barztyl-magnetic inline-flex items-center gap-2 rounded-full border border-white/50 px-5 py-3 shadow-2xl text-xs font-black uppercase tracking-widest text-white no-underline hover:border-white'><Server size={16} /> My Servers</a>
                        </div>
                    </div>
                </section>
                <div id='servers' className='barztyl-reveal'><View name='dashboard.serverList' /></div>
            </PageContentBlock>
        </PageStatus>
    );
}
