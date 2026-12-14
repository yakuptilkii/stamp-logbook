'use client';

import React from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { Download, Mail, ShieldCheck } from 'lucide-react';
import { useAppUI } from './ThemeProvider';

export function Footer() {
  const { openDownloadModal } = useAppUI();

  return (
    <footer className="border-t border-[var(--border-subtle)] bg-[var(--bg-surface)]">
      <div className="mx-auto max-w-7xl px-4 py-12 sm:px-6 lg:px-8">
        <div className="grid gap-10 lg:grid-cols-12">
          {/* Sol Marka & Gizlilik */}
          <div className="lg:col-span-5">
            <div className="flex items-center gap-3">
              <Image
                src="/stamp-logo.png"
                alt="STAMP - Logbook Tracker Logo"
                width={44}
                height={44}
                className="rounded-xl border border-sky-400/40"
              />
              <div>
                <div className="flex items-baseline gap-2">
                  <span className="text-lg font-black tracking-widest text-[var(--text-primary)] leading-none">
                    STAMP
                  </span>
                  <span className="text-[11px] font-extrabold tracking-wider text-sky-600 dark:text-sky-400">
                    LOGBOOK TRACKER
                  </span>
                </div>
                <div className="mt-1 text-xs font-medium text-[var(--text-secondary)]">
                  Uçak Bakım Teknisyenleri İçin OJT ve Deneyim Takip Uygulaması
                </div>
              </div>
            </div>

            <div className="mt-4 flex items-start gap-2.5 rounded-xl border border-emerald-500/25 bg-emerald-500/10 p-3.5 text-xs leading-relaxed text-[var(--text-primary)]">
              <ShieldCheck className="mt-0.5 h-4 w-4 shrink-0 text-emerald-500" />
              <span>
                <strong>Gizlilik Güvencesi:</strong> Bakım kayıtlarınız ve görev
                kartı fotoğraflarınız yalnızca kendi cihazınızda saklanır;
                izniniz olmadan hiçbir sunucuya gönderilmez.
              </span>
            </div>
          </div>

          {/* Orta Modül ve Yasal Bağlantılar */}
          <div className="grid grid-cols-2 gap-8 sm:grid-cols-4 lg:col-span-7">
            <div>
              <h3 className="text-xs font-extrabold uppercase tracking-wider text-[var(--text-primary)]">
                Modüller
              </h3>
              <ul className="mt-3 space-y-2.5 text-sm font-medium text-[var(--text-secondary)]">
                <li>
                  <Link href="/" className="hover:text-sky-500">
                    Ana Sayfa
                  </Link>
                </li>
                <li>
                  <Link href="/logbook" className="hover:text-sky-500">
                    Logbook
                  </Link>
                </li>
                <li>
                  <Link href="/experience" className="hover:text-sky-500">
                    Experience
                  </Link>
                </li>
                <li>
                  <Link href="/follow-up" className="hover:text-sky-500">
                    Follow-Up
                  </Link>
                </li>
              </ul>
            </div>

            <div>
              <h3 className="text-xs font-extrabold uppercase tracking-wider text-[var(--text-primary)]">
                Ekosistem
              </h3>
              <ul className="mt-3 space-y-2.5 text-sm font-medium text-[var(--text-secondary)]">
                <li>
                  <Link href="/pro" className="hover:text-sky-500">
                    STAMP Pro
                  </Link>
                </li>
                <li>
                  <button
                    type="button"
                    onClick={openDownloadModal}
                    className="hover:text-sky-500"
                  >
                    iOS ve Android İndir
                  </button>
                </li>
                <li>
                  <span className="font-mono-tech text-xs text-[var(--text-muted)]">
                    Sürüm v1.3.0 (B1.1 / B2)
                  </span>
                </li>
              </ul>
            </div>

            <div>
              <h3 className="text-xs font-extrabold uppercase tracking-wider text-[var(--text-primary)]">
                Yasal
              </h3>
              <ul className="mt-3 space-y-2.5 text-sm font-medium text-[var(--text-secondary)]">
                <li>
                  <Link href="/gizlilik" className="hover:text-sky-500">
                    Gizlilik Politikası
                  </Link>
                </li>
                <li>
                  <Link href="/kvkk" className="hover:text-sky-500">
                    KVKK Aydınlatma Metni
                  </Link>
                </li>
                <li>
                  <Link
                    href="/kullanim-kosullari"
                    className="hover:text-sky-500"
                  >
                    Kullanım Koşulları
                  </Link>
                </li>
              </ul>
            </div>

            <div>
              <h3 className="text-xs font-extrabold uppercase tracking-wider text-[var(--text-primary)]">
                Hemen Başlayın
              </h3>
              <p className="mt-3 text-xs leading-relaxed text-[var(--text-secondary)]">
                Vardiya sonu Excel doldurma zahmetini geride bırakın; bakım
                kayıtlarınızı saniyeler içinde tamamlayın.
              </p>
              <button
                type="button"
                onClick={openDownloadModal}
                className="mt-3 inline-flex h-10 w-full items-center justify-center gap-2 whitespace-nowrap rounded-xl bg-sky-600 px-3 text-xs font-extrabold text-white transition hover:bg-sky-500"
              >
                <Download className="h-3.5 w-3.5 shrink-0" />
                <span>Uygulamayı İndir</span>
              </button>
            </div>
          </div>
        </div>

        <div className="mt-10 flex flex-col items-center justify-between gap-3 border-t border-[var(--border-subtle)] pt-6 text-xs text-[var(--text-muted)] sm:flex-row">
          <span>
            © 2026 STAMP - Logbook Tracker (stamplogbook.app). Tüm hakları
            saklıdır.
          </span>
          <a
            href="mailto:destek@stamplogbook.app"
            className="inline-flex items-center gap-1.5 font-semibold text-[var(--text-secondary)] transition hover:text-sky-500"
          >
            <Mail className="h-3.5 w-3.5" />
            <span>destek@stamplogbook.app</span>
          </a>
        </div>
      </div>
    </footer>
  );
}
