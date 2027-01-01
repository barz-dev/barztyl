export interface BarztylAppearance {
    background_url: string;
    hero_image_url: string;
    splash_video_url?: string;
    welcome_title: string;
    welcome_text: string;
    announcement: string;
    accent_color: string;
    footer_text: string;
    chat_enabled: boolean;
}

export interface SiteSettings {
    name: string;
    logo: string | null;
    locale: string;
    userAvatarsEnabled: boolean;
    appearance?: BarztylAppearance;
    recaptcha: {
        enabled: boolean;
        siteKey: string;
    };
}
