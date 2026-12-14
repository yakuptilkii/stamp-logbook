import React from 'react';
import Link from 'next/link';
import { FileCheck2, Scale, ShieldCheck } from 'lucide-react';

interface LegalSection {
  title: string;
  paragraphs: string[];
  bullets?: string[];
}

interface LegalPageLayoutProps {
  activePath: '/gizlilik' | '/kvkk' | '/kullanim-kosullari';
  badge: string;
  title: string;
  updatedAt: string;
  lead: string;
  sections: LegalSection[];
}

const LEGAL_NAV = [
  {
    href: '/gizlilik' as const,
    label: 'Gizlilik Politikası',
    icon: ShieldCheck,
  },
  {
    href: '/kvkk' as const,
    label: 'KVKK Aydınlatma Metni',
    icon: Scale,
  },
  {
    href: '/kullanim-kosullari' as const,
    label: 'Kullanım Koşulları',
    icon: FileCheck2,
  },
];

export function LegalPageLayout({
  activePath,
  badge,
  title,
  updatedAt,
  lead,
  sections,
}: LegalPageLayoutProps) {
  return (
    <div className="mx-auto max-w-4xl px-4 py-12 sm:px-6 sm:py-16 lg:px-8">
      {/* Yasal Sayfalar Arası Hızlı Geçiş */}
      <nav
        aria-label="Yasal Bilgilendirme Menüsü"
        className="mb-8 flex flex-wrap gap-2"
      >
        {LEGAL_NAV.map((item) => {
          const Icon = item.icon;
          const active = item.href === activePath;
          return (
            <Link
              key={item.href}
              href={item.href}
              className={`inline-flex h-10 items-center gap-2 whitespace-nowrap rounded-xl border px-4 text-xs font-extrabold transition sm:text-sm ${
                active
                  ? 'border-sky-500/50 bg-sky-500/15 text-sky-600 dark:text-sky-400'
                  : 'border-[var(--border-strong)] bg-[var(--bg-surface)] text-[var(--text-secondary)] hover:text-[var(--text-primary)]'
              }`}
            >
              <Icon className="h-4 w-4 shrink-0" />
              <span>{item.label}</span>
            </Link>
          );
        })}
      </nav>

      {/* Başlık Kartı */}
      <div className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 sm:p-10">
        <span className="inline-block rounded-full bg-sky-500/15 px-3 py-1 font-mono-tech text-xs font-extrabold text-sky-500">
          {badge}
        </span>
        <h1 className="mt-3 text-2xl font-black tracking-tight text-[var(--text-primary)] sm:text-4xl">
          {title}
        </h1>
        <p className="mt-2 font-mono-tech text-xs font-semibold text-[var(--text-muted)]">
          Son Güncelleme: {updatedAt}
        </p>
        <p className="mt-4 text-sm leading-relaxed text-[var(--text-secondary)] sm:text-base">
          {lead}
        </p>

        <div className="mt-8 space-y-8 border-t border-[var(--border-subtle)] pt-8">
          {sections.map((sec) => (
            <section key={sec.title} className="space-y-3">
              <h2 className="text-lg font-extrabold text-[var(--text-primary)] sm:text-xl">
                {sec.title}
              </h2>
              {sec.paragraphs.map((p, idx) => (
                <p
                  key={idx}
                  className="text-sm leading-relaxed text-[var(--text-secondary)]"
                >
                  {p}
                </p>
              ))}
              {sec.bullets && sec.bullets.length > 0 && (
                <ul className="list-disc space-y-2 pl-5 text-sm leading-relaxed text-[var(--text-secondary)]">
                  {sec.bullets.map((b) => (
                    <li key={b}>{b}</li>
                  ))}
                </ul>
              )}
            </section>
          ))}
        </div>

        <div className="mt-10 rounded-2xl border border-emerald-500/25 bg-emerald-500/10 p-4 text-xs leading-relaxed text-[var(--text-primary)]">
          Gizlilik ve veri koruma konularındaki tüm sorularınız için{' '}
          <a
            href="mailto:destek@stamplogbook.app"
            className="font-extrabold text-sky-500 hover:underline"
          >
            destek@stamplogbook.app
          </a>{' '}
          adresi üzerinden bizimle iletişime geçebilirsiniz.
        </div>
      </div>
    </div>
  );
}
