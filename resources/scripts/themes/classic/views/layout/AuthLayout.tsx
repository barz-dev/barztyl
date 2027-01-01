import { cn, Main, type ViewProps } from '@/sdk/theme';
import { AuthBrandContext } from '../auth/brand';
import { getBootstrapSiteSettings } from '@/bootstrap';
import Splash from '@/components/barztyl/Splash';

export default function AuthLayout({ model, className, children }: ViewProps<'layout.auth'>) {
    const appearance = getBootstrapSiteSettings()?.appearance;
    const background = appearance?.background_url;
    return (
        <AuthBrandContext value={model.brand}>
            <div className={cn('min-h-screen pt-8 xl:pt-32', className)} style={background ? { backgroundImage: `linear-gradient(rgba(8,8,8,.68), rgba(8,8,8,.88)), url(${background})`, backgroundSize: 'cover', backgroundPosition: 'center' } : undefined}>
                <Splash background={background} /><Main>{children}</Main>
            </div>
        </AuthBrandContext>
    );
}
