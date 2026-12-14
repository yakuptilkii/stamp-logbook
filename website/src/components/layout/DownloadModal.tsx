'use client';

import React, { useEffect, useState } from 'react';
import Image from 'next/image';
import { AnimatePresence, motion } from 'framer-motion';
import {
  CheckCircle2,
  QrCode,
  ShieldCheck,
  Smartphone,
  X,
} from 'lucide-react';
import { useAppUI } from './ThemeProvider';

type DetectedOS = 'ios' | 'android' | 'desktop';

/**
 * Deterministik dekoratif/tarayıcı dostu QR matrisi (stamplogbook.app yönlendirme temsili)
 */
function StampQrSvg() {
  const size = 21;
  const cells: Array<{ x: number; y: number }> = [];

  const isFinder = (x: number, y: number, ox: number, oy: number) => {
    const dx = x - ox;
    const dy = y - oy;
    if (dx < 0 || dx > 6 || dy < 0 || dy > 6) return null;
    if (dx === 0 || dx === 6 || dy === 0 || dy === 6) return true;
    if (dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4) return true;
    return false;
  };

  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const f1 = isFinder(x, y, 0, 0);
      const f2 = isFinder(x, y, size - 7, 0);
      const f3 = isFinder(x, y, 0, size - 7);
      if (f1 !== null) {
        if (f1) cells.push({ x, y });
        continue;
      }
      if (f2 !== null) {
        if (f2) cells.push({ x, y });
        continue;
      }
      if (f3 !== null) {
        if (f3) cells.push({ x, y });
        continue;
      }
      // Timing & deterministic data pattern
      if (x === 6 || y === 6) {
        if ((x + y) % 2 === 0) cells.push({ x, y });
        continue;
      }
      const hash = (x * 37 + y * 17 + x * y * 13) % 11;
      if (hash < 5) cells.push({ x, y });
    }
  }

  return (
    <svg
      viewBox={`0 0 ${size} ${size}`}
      className="h-36 w-36 rounded-lg bg-white p-2.5 shadow-inner"
      aria-label="STAMP Mobil İndirme QR Kodu"
    >
      {cells.map((c) => (
        <rect
          key={`${c.x}-${c.y}`}
          x={c.x}
          y={c.y}
          width={0.92}
          height={0.92}
          rx={0.15}
          fill="#0B1120"
        />
      ))}
    </svg>
  );
}

export function DownloadModal() {
  const { isDownloadOpen, closeDownloadModal } = useAppUI();
  const [detectedOS, setDetectedOS] = useState<DetectedOS>('desktop');

  useEffect(() => {
    if (typeof navigator === 'undefined') return;
    const ua = navigator.userAgent.toLowerCase();
    if (/iphone|ipad|ipod/.test(ua)) {
      setDetectedOS('ios');
    } else if (/android/.test(ua)) {
      setDetectedOS('android');
    } else {
      setDetectedOS('desktop');
    }
  }, []);

  useEffect(() => {
    if (!isDownloadOpen) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') closeDownloadModal();
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [isDownloadOpen, closeDownloadModal]);

  return (
    <AnimatePresence>
      {isDownloadOpen && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center p-4"
          role="dialog"
          aria-modal="true"
          aria-labelledby="download-modal-title"
        >
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            onClick={closeDownloadModal}
            className="fixed inset-0 bg-slate-950/75 backdrop-blur-sm"
          />

          <motion.div
            initial={{ opacity: 0, scale: 0.95, y: 12 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            exit={{ opacity: 0, scale: 0.96, y: 10 }}
            transition={{ duration: 0.2 }}
            className="relative z-10 w-full max-w-xl overflow-hidden rounded-2xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 shadow-2xl sm:p-8"
          >
            <button
              type="button"
              onClick={closeDownloadModal}
              aria-label="Kapat"
              className="absolute right-4 top-4 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-elevated)] p-2 text-[var(--text-secondary)] transition hover:text-[var(--text-primary)]"
            >
              <X className="h-5 w-5" />
            </button>

            <div className="flex items-center gap-3.5">
              <Image
                src="/stamp-logo.png"
                alt="STAMP - Logbook Tracker Logo"
                width={48}
                height={48}
                className="rounded-xl border border-sky-400/40"
              />
              <div>
                <div className="inline-flex items-center gap-1.5 rounded-full bg-sky-500/15 px-2.5 py-0.5 text-xs font-bold text-sky-500 dark:text-sky-400">
                  <Smartphone className="h-3.5 w-3.5" />
                  <span>v1.3.0 · iOS ve Android</span>
                </div>
                <h2
                  id="download-modal-title"
                  className="mt-1 text-xl font-extrabold tracking-tight text-[var(--text-primary)]"
                >
                  STAMP Mobil Uygulamasını İndirin
                </h2>
              </div>
            </div>

            {detectedOS !== 'desktop' && (
              <div className="mt-4 flex items-center gap-2 rounded-xl border border-emerald-500/30 bg-emerald-500/10 px-3.5 py-2.5 text-xs font-semibold text-emerald-600 dark:text-emerald-400">
                <CheckCircle2 className="h-4 w-4 shrink-0" />
                <span>
                  {detectedOS === 'ios'
                    ? 'iOS cihaz algılandı. App Store bağlantısını kullanabilirsiniz.'
                    : 'Android cihaz algılandı. Google Play bağlantısını kullanabilirsiniz.'}
                </span>
              </div>
            )}

            <div className="mt-6 grid gap-5 sm:grid-cols-[1fr_auto] sm:items-center">
              <div className="space-y-3">
                <a
                  href="#google-play-yayin-hazirligi"
                  onClick={(e) => e.preventDefault()}
                  className={`flex items-center justify-between rounded-xl border px-4 py-3.5 transition ${
                    detectedOS === 'android'
                      ? 'border-sky-500 bg-sky-500/15 ring-2 ring-sky-500/30'
                      : 'border-[var(--border-strong)] bg-[var(--bg-elevated)] hover:border-sky-400/60'
                  }`}
                >
                  <div>
                    <div className="text-[11px] font-semibold uppercase tracking-wider text-[var(--text-secondary)]">
                      Android (ARM64 · v1.3.0)
                    </div>
                    <div className="text-base font-extrabold text-[var(--text-primary)]">
                      Google Play Store
                    </div>
                  </div>
                  <span className="rounded-md bg-emerald-500/15 px-2.5 py-1 font-mono-tech text-xs font-bold text-emerald-600 dark:text-emerald-400">
                    Yakında
                  </span>
                </a>

                <a
                  href="#app-store-yayin-hazirligi"
                  onClick={(e) => e.preventDefault()}
                  className={`flex items-center justify-between rounded-xl border px-4 py-3.5 transition ${
                    detectedOS === 'ios'
                      ? 'border-sky-500 bg-sky-500/15 ring-2 ring-sky-500/30'
                      : 'border-[var(--border-strong)] bg-[var(--bg-elevated)] hover:border-sky-400/60'
                  }`}
                >
                  <div>
                    <div className="text-[11px] font-semibold uppercase tracking-wider text-[var(--text-secondary)]">
                      iOS 15.0+ (iPhone ve iPad)
                    </div>
                    <div className="text-base font-extrabold text-[var(--text-primary)]">
                      Apple App Store
                    </div>
                  </div>
                  <span className="rounded-md bg-amber-500/15 px-2.5 py-1 font-mono-tech text-xs font-bold text-amber-600 dark:text-amber-400">
                    TestFlight · Yakında
                  </span>
                </a>
              </div>

              <div className="flex flex-col items-center justify-center rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-elevated)] p-3.5 text-center">
                <StampQrSvg />
                <div className="mt-2 flex items-center gap-1 text-[11px] font-bold text-[var(--text-secondary)]">
                  <QrCode className="h-3.5 w-3.5 text-sky-500" />
                  <span>Kamerayla Okutun</span>
                </div>
              </div>
            </div>

            <div className="mt-5 flex items-start gap-2.5 rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-main)] p-3.5 text-xs leading-relaxed text-[var(--text-secondary)]">
              <ShieldCheck className="mt-0.5 h-4 w-4 shrink-0 text-emerald-500" />
              <span>
                <strong className="text-[var(--text-primary)]">
                  Cihaz İçi Veri Güvenliği:
                </strong>{' '}
                OJT kayıtlarınız, deneyim geçmişiniz ve görev kartı
                fotoğraflarınız yalnızca telefonunuzda saklanır; buluta
                yüklenmez.
              </span>
            </div>
          </motion.div>
        </div>
      )}
    </AnimatePresence>
  );
}
