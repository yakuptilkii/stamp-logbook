import type { Metadata } from 'next';
import { JetBrains_Mono, Plus_Jakarta_Sans } from 'next/font/google';
import './globals.css';
import { AppUIProvider } from '@/components/layout/ThemeProvider';
import { Navbar } from '@/components/layout/Navbar';
import { Footer } from '@/components/layout/Footer';
import { DownloadModal } from '@/components/layout/DownloadModal';

const plusJakarta = Plus_Jakarta_Sans({
  subsets: ['latin', 'latin-ext'],
  weight: ['500', '600', '700', '800'],
  variable: '--font-sans',
  display: 'swap',
});

const jetbrainsMono = JetBrains_Mono({
  subsets: ['latin', 'latin-ext'],
  weight: ['500', '700'],
  variable: '--font-mono',
  display: 'swap',
});

export const metadata: Metadata = {
  metadataBase: new URL('https://stamplogbook.app'),
  title: {
    default: 'STAMP - Logbook Tracker | Uçak Bakım OJT ve Deneyim Takip Uygulaması',
    template: '%s | STAMP - Logbook Tracker',
  },
  description:
    'Uçak bakım kayıtlarınızı 30 saniyede tamamlayın. B1 ve B2 OJT katalog takibi, akıllı Excel içe ve dışa aktarma, yapay zeka destekli görev kartı tarama ve arıza takip defteri.',
  keywords: [
    'STAMP',
    'STAMP Logbook Tracker',
    'uçak bakım logbook',
    'SHGM logbook',
    'EASA Part-66 B1 B2',
    'OJT defteri',
    'aircraft maintenance logbook',
    'ATA chapter takibi',
  ],
  icons: {
    icon: '/stamp-icon-512.png',
    apple: '/apple-touch-icon.png',
  },
  openGraph: {
    title: 'STAMP - Logbook Tracker | Uçak Bakım Kayıtlarınızı 30 Saniyede Tamamlayın',
    description:
      'B1 ve B2 OJT kayıtlarınızı iş başında girin, Defter Denetçisi ile hataları yakalayın, Uçak Hafızası ve Deneyim Karnesi ile saha tecrübenizi yönetin.',
    url: 'https://stamplogbook.app',
    siteName: 'STAMP - Logbook Tracker',
    locale: 'tr_TR',
    type: 'website',
    images: [
      {
        url: '/og-image.png',
        width: 1200,
        height: 630,
        alt: 'STAMP - Logbook Tracker',
      },
    ],
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html
      lang="tr"
      className={`dark ${plusJakarta.variable} ${jetbrainsMono.variable}`}
      suppressHydrationWarning
    >
      <head>
        <script
          dangerouslySetInnerHTML={{
            __html: `try{var t=localStorage.getItem('stamp-hangar-theme');if(t==='light'){document.documentElement.classList.remove('dark');document.documentElement.classList.add('light');}}catch(e){}`,
          }}
        />
      </head>
      <body className="min-h-screen flex flex-col antialiased selection:bg-sky-500/30">
        <AppUIProvider>
          <Navbar />
          <main className="flex-1">{children}</main>
          <Footer />
          <DownloadModal />
        </AppUIProvider>
      </body>
    </html>
  );
}
