import { ArrowUp, Bot, Layers, LifeBuoy, ShoppingBag, LogOut, MessageCircle, Moon, Sun, Trophy, UserCog } from 'lucide-react';
import { useEffect, useState } from 'react';
import { Avatar, DropdownMenu, Icon, PanelLink, SpinnerOverlay, Tooltip } from '@/sdk';
import { Main, Slot, View, type AppLayoutLink, type AppLayoutModel, type ViewProps } from '@/sdk/theme';
import { getBootstrapSiteSettings } from '@/bootstrap';

const navItemClass = [
    'flex h-full shrink-0 items-center px-3 sm:px-6 no-underline text-muted-foreground cursor-pointer',
    'transition-[background-color,border-color,color,box-shadow] duration-150 hover:bg-popover hover:border-border active:bg-popover/80',
    'hover:text-foreground active:text-foreground',
    'hover:shadow-navigation-active active:shadow-navigation-active',
    'data-[status=active]:shadow-navigation-active',
].join(' ');

const schemeLabels = { dark: 'Dark', light: 'Light' } as const;

function LinkIcon({ link, user }: { link: AppLayoutLink; user: AppLayoutModel['user'] }) {
    if (link.id === 'account') {
        return (
            <span className='flex items-center w-5 h-5'>
                <Avatar name={user.uuid} image={user.avatar} />
            </span>
        );
    }

    return <Icon icon={link.id === 'admin' ? UserCog : link.id === 'chat' ? MessageCircle : link.id === 'leaderboard' ? Trophy : link.id === 'mcp' ? Bot : link.id === 'support' ? LifeBuoy : link.id === 'store' ? ShoppingBag : Layers} />;
}

/** Only rendered when the theme offers more than one scheme. */
function SchemeMenu({
    model,
    setScheme,
}: {
    model: AppLayoutModel;
    setScheme: NonNullable<AppLayoutModel['setScheme']>;
}) {
    return (
        <DropdownMenu
            triggerClassName={navItemClass}
            triggerContent={
                <>
                    <Icon icon={model.scheme === 'light' ? Sun : Moon} aria-hidden />
                    <span className='sr-only'>Color scheme</span>
                </>
            }
        >
            {model.schemes.map((scheme) => (
                <DropdownMenu.Item key={scheme} checked={scheme === model.preference} onClick={() => setScheme(scheme)}>
                    {schemeLabels[scheme]}
                </DropdownMenu.Item>
            ))}
            <DropdownMenu.Item checked={model.preference === 'system'} onClick={() => setScheme('system')}>
                System
            </DropdownMenu.Item>
        </DropdownMenu>
    );
}

function NavigationBar({ model }: { model: AppLayoutModel }) {
    return (
        <div className='sticky top-0 z-40 w-full border-b border-border bg-background/95 shadow-none overflow-x-auto scrollbar-none [&::-webkit-scrollbar]:hidden'>
            <SpinnerOverlay visible={model.signingOut} />
            <div className='mx-auto flex h-14 w-full max-w-panel flex-nowrap items-center'>
                <div id='logo' className='min-w-0 shrink'>
                    <PanelLink
                        destination={{ to: '/' }}
                        className='block truncate text-xl sm:text-2xl font-header font-medium px-4 no-underline text-foreground hover:text-accent transition-colors duration-150'
                    >
                        {model.brand.logoUrl ? (
                            <img src={model.brand.logoUrl} alt={model.brand.name} className='h-8 w-auto' />
                        ) : (
                            model.brand.name
                        )}
                    </PanelLink>
                </div>
                <div className='flex h-full min-w-0 flex-1 flex-nowrap items-center justify-end overflow-x-auto scrollbar-none [&::-webkit-scrollbar]:hidden'>
                    <Slot name='nav.items.before' />
                    <View name='app.search' className={navItemClass} />
                    {model.links.map((link) => (
                        <Tooltip key={link.id} placement='bottom' content={link.label}>
                            <PanelLink
                                destination={link.destination}
                                exact={link.exact}
                                className={navItemClass}
                                aria-label={link.label}
                            >
                                <LinkIcon link={link} user={model.user} />
                            </PanelLink>
                        </Tooltip>
                    ))}
                    {model.setScheme && <SchemeMenu model={model} setScheme={model.setScheme} />}
                    <Tooltip placement='bottom' content='Sign Out'>
                        <button type='button' aria-label='Sign Out' onClick={model.signOut} className={navItemClass}>
                            <Icon icon={LogOut} />
                        </button>
                    </Tooltip>
                    <Slot name='nav.items.after' />
                </div>
            </div>
        </div>
    );
}

export default function AppLayout({ model, className, children }: ViewProps<'layout.app'>) {
    const appearance = getBootstrapSiteSettings()?.appearance;
    const background = appearance?.background_url;
    const [showBackToTop, setShowBackToTop] = useState(false);
    const [splash, setSplash] = useState(() => !sessionStorage.getItem('barztyl-splash'));
    const [hello, setHello] = useState(true);
    const [accent, setAccent] = useState(() => localStorage.getItem('barztyl-accent') || '#2563eb');
    useEffect(() => { document.documentElement.style.setProperty('--accent', accent); localStorage.setItem('barztyl-accent', accent); }, [accent]);
    useEffect(() => { if (splash) return undefined; const t = setTimeout(() => setHello(false), 2500); return () => clearTimeout(t); }, [splash]);
    const finishSplash = () => { setSplash(false); sessionStorage.setItem('barztyl-splash','1'); };
    useEffect(() => {
        const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
        const onScroll = () => setShowBackToTop(window.scrollY > 600);
        onScroll();
        window.addEventListener('scroll', onScroll, { passive: true });
        const cleanups: Array<() => void> = [() => window.removeEventListener('scroll', onScroll)];
        if (!reduced && window.matchMedia('(hover: hover)').matches) {
            document.querySelectorAll<HTMLElement>('.barztyl-magnetic, .barztyl-tilt, .barztyl-spotlight').forEach((el) => {
                const move = (event: MouseEvent) => {
                    const rect = el.getBoundingClientRect();
                    const x = event.clientX - rect.left;
                    const y = event.clientY - rect.top;
                    el.style.setProperty('--mx', `${x}px`);
                    el.style.setProperty('--my', `${y}px`);
                    if (el.classList.contains('barztyl-magnetic')) {
                        el.style.transform = `translate(${(x - rect.width / 2) * 0.12}px, ${(y - rect.height / 2) * 0.18}px)`;
                    }
                    if (el.classList.contains('barztyl-tilt')) {
                        el.style.transform = `perspective(900px) rotateX(${((y / rect.height) - 0.5) * -2}deg) rotateY(${((x / rect.width) - 0.5) * 2}deg)`;
                    }
                };
                const leave = () => { el.style.transform = ''; };
                el.addEventListener('mousemove', move);
                el.addEventListener('mouseleave', leave);
                cleanups.push(() => { el.removeEventListener('mousemove', move); el.removeEventListener('mouseleave', leave); });
            });
        }
        const reveal = document.querySelectorAll<HTMLElement>('.barztyl-reveal');
        if (reduced || !('IntersectionObserver' in window)) {
            reveal.forEach((el) => el.classList.add('is-visible'));
        } else {
            const observer = new IntersectionObserver((entries) => entries.forEach((entry) => {
                if (entry.isIntersecting) { entry.target.classList.add('is-visible'); observer.unobserve(entry.target); }
            }), { threshold: 0.08 });
            reveal.forEach((el) => observer.observe(el));
            cleanups.push(() => observer.disconnect());
        }
        return () => cleanups.forEach((fn) => fn());
    }, []);
    return (
        <div className={className} style={background ? { backgroundImage: `linear-gradient(color-mix(in srgb, var(--background) 94%, transparent), color-mix(in srgb, var(--background) 97%, transparent)), url(${background})`, backgroundSize: 'cover', backgroundPosition: 'center top', backgroundRepeat: 'no-repeat', minHeight: '100vh' } : undefined}>
            {splash && <div onAnimationEnd={finishSplash} className='barztyl-splash fixed inset-0 z-[100] flex items-center justify-center overflow-hidden bg-[#0a0c12] text-white'><img src={background || '/images/barztyl-anime-background.webp'} alt='' className='barztyl-splash-img absolute inset-0 h-full w-full object-cover opacity-60' /><div className='relative text-center'><img src='/images/barztyl-chibi.svg' alt='' className='mx-auto h-28 w-28' /><p className='mt-4 text-xs font-black uppercase tracking-[.4em] text-blue-400'>Barztyl</p><h1 className='mt-2 text-5xl font-black'>Domain Expansion_</h1><div className='mx-auto mt-6 h-1 w-48 overflow-hidden bg-white/20'><div className='barztyl-loading h-full bg-blue-500' /></div></div></div>}
            {hello && !splash && <div className='fixed left-1/2 top-20 z-[90] -translate-x-1/2 border border-border bg-foreground px-5 py-3 font-black text-background shadow-xl'>Hello, {model.user.username} 👋</div>}
            <NavigationBar model={model} />
            <Main>{children}</Main>
            <footer className='mx-auto flex w-full max-w-panel flex-wrap justify-between gap-2 px-4 pb-24 pt-8 text-[10px] font-black uppercase tracking-[.28em] text-muted-foreground sm:px-6 lg:pb-8'>
                <span>{appearance?.footer_text || 'BARZTYL — BUILT WITH CURIOSITY'}</span><span>Chat expires in 12H</span>
            </footer>
            <nav className='fixed inset-x-3 bottom-3 z-50 flex flex-nowrap overflow-x-auto border border-border bg-card shadow-none lg:hidden'>
                {model.links.map((link) => (
                    <PanelLink key={link.id} destination={link.destination} exact={link.exact} aria-label={`Mobile ${link.label}`} className='flex shrink-0 flex-col items-center gap-1 px-3 py-3 text-[10px] font-black uppercase tracking-wider text-muted-foreground no-underline data-[status=active]:text-blue-500'>
                        <LinkIcon link={link} user={model.user} />{link.id === 'account' ? 'Account' : link.label}
                    </PanelLink>
                ))}
            </nav>
            <div className='fixed bottom-24 left-4 z-50 hidden items-center gap-1 border border-border bg-card p-2 md:flex lg:bottom-6' aria-label='Accent color'>{['#2563eb','#dc2626','#16a34a','#9333ea','#ea580c','#0891b2'].map(c=><button key={c} type='button' aria-label={`Accent ${c}`} onClick={()=>setAccent(c)} className='h-4 w-4 border border-border' style={{background:c}} />)}</div>
            {showBackToTop && (
                <button type='button' aria-label='Back to top' onClick={() => window.scrollTo({ top: 0, behavior: 'smooth' })} className='barztyl-magnetic fixed bottom-24 right-4 z-50 flex h-11 w-11 items-center justify-center border border-border bg-foreground text-background lg:bottom-6'>
                    <ArrowUp size={18} />
                </button>
            )}
        </div>
    );
}
