import { useState } from 'react';

export default function Splash({ background }: { background?: string }) {
    const [visible, setVisible] = useState(true);
    if (!visible) return null;
    return (
        <div
            onAnimationEnd={(event) => {
                if (event.target === event.currentTarget) setVisible(false);
            }}
            className='barztyl-splash fixed inset-0 z-[100] flex items-center justify-center overflow-hidden bg-[#0a0c12] text-white'
            aria-label='Barztyl splash'
        >
            <img src={background || '/images/barztyl-anime-background.webp'} alt='' className='barztyl-splash-img absolute inset-0 h-full w-full object-cover opacity-60' />
            <div className='relative text-center'>
                <img src='/images/barztyl-chibi.svg' alt='' className='mx-auto h-28 w-28 drop-shadow-2xl' />
                <p className='mt-4 text-xs font-black uppercase tracking-[.4em] text-blue-400'>Barztyl</p>
                <h1 className='mt-2 text-5xl font-black'>Domain Expansion_</h1>
                <div className='mx-auto mt-6 h-1 w-48 overflow-hidden rounded-full bg-white/20'>
                    <div className='barztyl-loading h-full bg-blue-500' />
                </div>
            </div>
        </div>
    );
}
