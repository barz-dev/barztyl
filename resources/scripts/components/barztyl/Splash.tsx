import { useEffect, useRef, useState } from 'react';
import { getBootstrapSiteSettings } from '@/bootstrap';

export default function Splash({ background }: { background?: string }) {
    const [visible, setVisible] = useState(true);
    const [videoFailed, setVideoFailed] = useState(false);
    const [seconds, setSeconds] = useState(0);
    const videoRef = useRef<HTMLVideoElement>(null);
    const videoUrl = getBootstrapSiteSettings()?.appearance?.splash_video_url || '/videos/barztyl-splash.mp4';

    useEffect(() => {
        const video = videoRef.current;
        if (!video || videoFailed) return;
        video.muted = true;
        const play = () => video.play().catch(() => undefined);
        play();
        const retry = setInterval(() => {
            if (video.paused && !video.ended) play();
        }, 1000);
        return () => clearInterval(retry);
    }, [videoFailed]);

    if (!visible) return null;

    if (!videoFailed) {
        return (
            <div className='fixed inset-0 z-[100] flex items-center justify-center overflow-hidden bg-black text-white' aria-label='Barztyl splash video'>
                <video
                    ref={videoRef}
                    src={`${videoUrl}${videoUrl.includes('?') ? '&' : '?'}v=3`}
                    autoPlay
                    muted
                    playsInline
                    preload='auto'
                    onTimeUpdate={(event) => setSeconds(Math.floor(event.currentTarget.currentTime))}
                    onEnded={() => setVisible(false)}
                    onError={() => setVideoFailed(true)}
                    className='max-h-full max-w-full object-contain'
                />
                <div className='absolute bottom-6 left-1/2 -translate-x-1/2 rounded-full bg-black/55 px-5 py-2 text-xs font-black uppercase tracking-[.3em] shadow-2xl backdrop-blur'>
                    Barztyl · {seconds}s
                </div>
            </div>
        );
    }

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
