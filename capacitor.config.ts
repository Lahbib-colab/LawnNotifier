import type { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'ai.lahbib.lawnnotifier',
  appName: 'LawnNotifier',
  webDir: 'www',
  backgroundColor: '#09090f',
  ios: {
    contentInset: 'never',          // l'app gère elle-même les safe areas (env(safe-area-inset-*))
    allowsLinkPreview: false,
    limitsNavigationsToAppBoundDomains: false
  },
  plugins: {
    SplashScreen: { launchAutoHide: false, backgroundColor: '#09090f', showSpinner: false },
    StatusBar:    { style: 'DARK', overlaysWebView: true },
    Keyboard:     { resize: 'none' },
    LocalNotifications: { smallIcon: 'ic_stat_icon', iconColor: '#30d158' }
  }
};
export default config;
