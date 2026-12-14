'use client';

import React, { useState } from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { Download, Menu, Moon, Sun, X } from 'lucide-react';
import { useAppUI } from './ThemeProvider';

const NAV_ITEMS = [
  { href: '/', label: 'Ana Sayfa' },
  { href: '/logbook', label: 'Logbook' },
  { href: '/experience', label: 'Experience' },
  { href: '/follow-up', label: 'Follow-Up' },
  { href: '/pro', label: 'STAMP Pro' },
] as const;

export function Navbar() {
  const pathname = usePathname();
  const { theme, toggleTheme, openDownloadModal } = useAppUI();
  const [mobileOpen, setMobileOpen] = useState(false);

  return (
    <header
      className="sticky top-0 z-40 border-b border-[var(--border-subtle)] backdrop-blur-xl"
      style={{ backgroundColor: 'var(--nav-glass)' }}
    >
      <div className="mx-auto flex h-16 max-w-7xl items-center justify-between gap-4 px-4 sm:px-6 lg:px-8">
        {/* Sol: STAMP - LOGBOOK TRACKER */}
        <Link
          href="/"
          className="inline-flex h-10 shrink-0 items-center gap-2.5 whitespace-nowrap focus:outline-none"
          onClick={() => setMobileOpen(false)}
        >
          <Image
            src="/stamp-logo.png"
            alt="STAMP - Logbook Tracker Logo"
            width={36}
            height={36}
            priority
            className="h-9 w-9 shrink-0 rounded-xl border border-sky-400/50 shadow-sm"
          />
          <div className="flex flex-col justify-center leading-none">
            <span className="text-base font-black tracking-widest text-[var(--text-primary)] leading-none">
              STAMP
            </span>
            <span className="mt-1 text-[10px] font-extrabold tracking-wider text-sky-600 dark:text-sky-400 leading-none">
              LOGBOOK TRACKER
            </span>
          </div>
        </Link>

        {/* Orta: Tek Satır Dengeli Sayfa Bağlantıları */}
        <nav
          className="hidden items-center gap-0.5 md:flex lg:gap-1"
          aria-label="Ana Menü"
        >
          {NAV_ITEMS.map((item) => {
            const active = pathname === item.href;
            return (
              <Link
                key={item.href}
                href={item.href}
                className={`inline-flex h-10 shrink-0 items-center justify-center whitespace-nowrap rounded-xl px-2.5 text-sm font-bold leading-none transition lg:px-3.5 ${
                  active
                    ? 'bg-sky-500/15 text-sky-600 dark:text-sky-400'
                    : 'text-[var(--text-secondary)] hover:bg-[var(--bg-elevated)] hover:text-[var(--text-primary)]'
                }`}
              >
                {item.label}
              </Link>
            );
          })}
        </nav>

        {/* Sağ: İkon Tema Butonu + Uygulamayı İndir */}
        <div className="flex shrink-0 items-center gap-2">
          <button
            type="button"
            onClick={toggleTheme}
            aria-label="Temayı Değiştir"
            title={theme === 'dark' ? 'Açık Temaya Geç' : 'Koyu Temaya Geç'}
            className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border border-[var(--border-strong)] bg-[var(--bg-elevated)] text-[var(--text-primary)] transition hover:border-sky-500/50"
          >
            {theme === 'dark' ? (
              <Sun className="h-4 w-4 text-amber-400" />
            ) : (
              <Moon className="h-4 w-4 text-sky-600" />
            )}
          </button>

          <button
            type="button"
            onClick={openDownloadModal}
            className="hidden h-10 shrink-0 items-center justify-center gap-2 whitespace-nowrap rounded-xl bg-sky-600 px-3.5 text-sm font-extrabold leading-none text-white shadow-md shadow-sky-600/20 transition hover:bg-sky-500 sm:inline-flex lg:px-4"
          >
            <Download className="h-4 w-4 shrink-0" />
            <span>Uygulamayı İndir</span>
          </button>

          <button
            type="button"
            onClick={() => setMobileOpen((v) => !v)}
            aria-label="Mobil Menüyü Aç veya Kapat"
            className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border border-[var(--border-strong)] bg-[var(--bg-elevated)] text-[var(--text-primary)] md:hidden"
          >
            {mobileOpen ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
          </button>
        </div>
      </div>

      {/* Mobil Açılır Menü */}
      {mobileOpen && (
        <div className="border-t border-[var(--border-subtle)] bg-[var(--bg-surface)] px-4 pb-5 pt-3 md:hidden">
          <div className="flex flex-col space-y-1">
            {NAV_ITEMS.map((item) => {
              const active = pathname === item.href;
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  onClick={() => setMobileOpen(false)}
                  className={`flex h-10 items-center whitespace-nowrap rounded-xl px-3.5 text-sm font-bold ${
                    active
                      ? 'bg-sky-500/15 text-sky-600 dark:text-sky-400'
                      : 'text-[var(--text-secondary)]'
                  }`}
                >
                  {item.label}
                </Link>
              );
            })}
            <button
              type="button"
              onClick={() => {
                setMobileOpen(false);
                openDownloadModal();
              }}
              className="mt-2 flex h-11 w-full items-center justify-center gap-2 whitespace-nowrap rounded-xl bg-sky-600 px-4 text-sm font-extrabold text-white"
            >
              <Download className="h-4 w-4 shrink-0" />
              <span>Uygulamayı İndir</span>
            </button>
          </div>
        </div>
      )}
    </header>
  );
}
