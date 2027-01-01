import { useAppForm, Form } from '@/components/form';
import type { AdminSettings } from '@/api/admin/settings/queries';
import { useAdminLanguages } from '@/api/admin/languages/queries';
import { updateAdminGeneralSettingsInput, useUpdateAdminGeneralSettings } from '@/api/admin/settings/queries';
import TitledGreyBox from '@/components/elements/TitledGreyBox';
import { languageOptions } from '@/components/admin/languageOptions';

export default function GeneralSettingsForm({ settings }: { settings: AdminSettings }) {
    const readOnly = settings.meta.load_environment_only;
    const updateGeneralSettings = useUpdateAdminGeneralSettings();
    const { data: languages, isLoading: languagesLoading } = useAdminLanguages();
    const languagesList = languageOptions(languages, settings.general['app:locale']);

    const form = useAppForm({
        defaultValues: {
            name: settings.general['app:name'],
            twoFactorRequired: settings.general['pterodactyl:auth:2fa_required'],
            userAvatarsEnabled: settings.general['pterodactyl:client_features:avatars:enabled'],
            locale: settings.general['app:locale'],
            backgroundUrl: (settings.general as unknown as Record<string, string>)['barztyl:appearance:background_url'] ?? '',
            heroImageUrl: (settings.general as unknown as Record<string, string>)['barztyl:appearance:hero_image_url'] ?? '',
            splashVideoUrl: (settings.general as unknown as Record<string, string>)['barztyl:appearance:splash_video_url'] ?? '/videos/barztyl-splash.mp4',
            welcomeTitle: (settings.general as unknown as Record<string, string>)['barztyl:appearance:welcome_title'] ?? '',
            welcomeText: (settings.general as unknown as Record<string, string>)['barztyl:appearance:welcome_text'] ?? '',
            announcement: (settings.general as unknown as Record<string, string>)['barztyl:appearance:announcement'] ?? '',
            accentColor: (settings.general as unknown as Record<string, string>)['barztyl:appearance:accent_color'] ?? '#2563eb',
            footerText: (settings.general as unknown as Record<string, string>)['barztyl:appearance:footer_text'] ?? '',
            chatEnabled: (settings.general as unknown as Record<string, unknown>)['barztyl:appearance:chat_enabled'] !== false,
            maxMemory: Number((settings.general as unknown as Record<string, string>)['barztyl:appearance:max_memory'] ?? 0),
            maxCpu: Number((settings.general as unknown as Record<string, string>)['barztyl:appearance:max_cpu'] ?? 0),
            maxDisk: Number((settings.general as unknown as Record<string, string>)['barztyl:appearance:max_disk'] ?? 0),
            storeEnabled: (settings.general as unknown as Record<string, unknown>)['barztyl:appearance:store_enabled'] === true,
        },
        onSubmit: async ({ value }) => {
            if (readOnly) {
                return;
            }

            try {
                await updateGeneralSettings.mutateAsync(updateAdminGeneralSettingsInput(value));
            } catch {
                // Error toast is handled by the mutation.
            }
        },
    });

    return (
        <Form form={form}>
            <TitledGreyBox title='General'>
                <form.AppField name='name'>
                    {(field) => (
                        <field.TextField
                            type='text'
                            id='app_name'
                            label='Company Name'
                            description='The name of your company, used throughout the Panel.'
                            disabled={readOnly}
                        />
                    )}
                </form.AppField>
                <div className='mt-4'>
                    <form.AppField name='twoFactorRequired'>
                        {(field) => (
                            <field.SelectField
                                id='twoFactorRequired'
                                label='Require 2-Factor Authentication'
                                options={[
                                    { value: 0, label: 'Not Required' },
                                    { value: 1, label: 'Required for Admins' },
                                    { value: 2, label: 'Required for All Users' },
                                ]}
                                disabled={readOnly}
                            />
                        )}
                    </form.AppField>
                </div>
                <div className='mt-4'>
                    <form.AppField name='locale'>
                        {(field) => (
                            <field.SelectField
                                id='app_locale'
                                label='Default Language'
                                options={languagesList}
                                disabled={readOnly || (languagesLoading && !languages)}
                                placeholder='Select a language'
                                description='The default language used for the Panel.'
                            />
                        )}
                    </form.AppField>
                </div>
                <div className='mt-6'>
                    <form.AppField name='userAvatarsEnabled'>
                        {(field) => (
                            <field.SwitchField
                                label='User Avatars'
                                description='Should users be allowed to use custom avatars on their profiles?'
                                disabled={readOnly}
                            />
                        )}
                    </form.AppField>
                </div>

                <div className='mt-8 border-t border-border pt-6'>
                    <h3 className='text-sm font-black uppercase tracking-[.25em]'>Barztyl Appearance</h3>
                    <p className='mt-1 text-xs text-muted-foreground'>Background, hero image, welcome text, announcement, accent, footer, dan global chat. URL gambar bisa /images/... atau https://...</p>
                </div>
                <div className='mt-4 grid gap-4 md:grid-cols-2'>
                    <form.AppField name='backgroundUrl'>{(field) => <field.TextField type='text' id='background_url' label='Background Image URL' disabled={readOnly} />}</form.AppField>
                    <form.AppField name='heroImageUrl'>{(field) => <field.TextField type='text' id='hero_image_url' label='Hero Image URL' disabled={readOnly} />}</form.AppField>
                    <form.AppField name='splashVideoUrl'>{(field) => <field.TextField type='text' id='splash_video_url' label='Splash Video URL' disabled={readOnly} />}</form.AppField>
                    <form.AppField name='welcomeTitle'>{(field) => <field.TextField type='text' id='welcome_title' label='Welcome Title' disabled={readOnly} />}</form.AppField>
                    <form.AppField name='accentColor'>{(field) => <field.TextField type='color' id='accent_color' label='Accent Color' disabled={readOnly} />}</form.AppField>
                </div>
                <div className='mt-4'><form.AppField name='welcomeText'>{(field) => <field.TextAreaField id='welcome_text' label='Welcome Text' rows={3} disabled={readOnly} />}</form.AppField></div>
                <div className='mt-4'><form.AppField name='announcement'>{(field) => <field.TextAreaField id='announcement' label='Announcement Banner' rows={2} disabled={readOnly} />}</form.AppField></div>
                <div className='mt-4'><form.AppField name='footerText'>{(field) => <field.TextField type='text' id='footer_text' label='Footer Text' disabled={readOnly} />}</form.AppField></div>
                <div className='mt-8 border-t border-border pt-6'><h3 className='text-sm font-black uppercase tracking-[.25em]'>Resource Limits</h3><p className='mt-1 text-xs text-muted-foreground'>Batas global maksimum per server. 0 = unlimited. Contoh RAM 4096 = 4GB, CPU 200 = 2 core, Disk 10240 = 10GB. Server melebihi batas disuspend otomatis tiap 5 menit. Limit per server diatur di Admin → Servers → pilih server → Build → Resource Management.</p></div>
                <div className='mt-4 grid gap-4 md:grid-cols-3'>
                    <form.AppField name='maxMemory'>{(field) => <field.TextField type='number' id='max_memory' label='Max RAM (MB)' disabled={readOnly} />}</form.AppField>
                    <form.AppField name='maxCpu'>{(field) => <field.TextField type='number' id='max_cpu' label='Max CPU (%)' disabled={readOnly} />}</form.AppField>
                    <form.AppField name='maxDisk'>{(field) => <field.TextField type='number' id='max_disk' label='Max Disk (MB)' disabled={readOnly} />}</form.AppField>
                </div>
                <div className='mt-6'><form.AppField name='chatEnabled'>{(field) => <field.SwitchField label='Global Chat' description='Enable the all-user chat room. Messages expire after 12 hours.' disabled={readOnly} />}</form.AppField></div>
                <div className='flex justify-end mt-4'>
                    <form.AppForm>
                        <form.SubmitButton disabled={readOnly}>Save Changes</form.SubmitButton>
                    </form.AppForm>
                </div>
            </TitledGreyBox>
        </Form>
    );
}
