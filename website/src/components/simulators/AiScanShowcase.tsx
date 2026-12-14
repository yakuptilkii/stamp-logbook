'use client';

import React from 'react';
import { motion } from 'framer-motion';
import { CheckCircle2, Sparkles } from 'lucide-react';

const DETECTED_SUMMARY = [
  { label: 'Uçak & Tescil', value: 'A320 · TC-DMA' },
  { label: 'ATA & İş Emri', value: 'ATA 32-41 · WO-260311' },
  { label: 'Tarih & İstasyon', value: '26.11.2026 · IST' },
];

export function AiScanShowcase() {
  return (
    <div className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 shadow-lg sm:p-10">
      <div className="grid items-center gap-8 lg:grid-cols-12">
        {/* Sol: Sadeleştirilmiş Task Card Görseli */}
        <div className="lg:col-span-6">
          <div className="relative overflow-hidden rounded-2xl border border-sky-500/40 bg-[#0B1120] p-5 text-slate-100 shadow-xl">
            <motion.div
              animate={{ y: [0, 175, 0] }}
              transition={{ duration: 4.2, repeat: Infinity, ease: 'easeInOut' }}
              className="pointer-events-none absolute inset-x-4 top-4 z-10 h-0.5 bg-gradient-to-r from-transparent via-sky-400 to-transparent shadow-[0_0_12px_2px_rgba(56,189,248,0.75)]"
            />

            <div className="rounded-xl border border-slate-800 bg-slate-900/95 p-4 font-mono-tech text-xs">
              <div className="flex items-center justify-between border-b border-slate-800 pb-2 text-[10px] text-slate-400">
                <span>MAINTENANCE TASK CARD</span>
                <span className="text-sky-400">AI OCR</span>
              </div>

              <div className="mt-3 grid grid-cols-2 gap-2.5">
                <div className="rounded-lg border border-emerald-400/40 bg-emerald-500/10 p-2.5">
                  <div className="text-[9px] text-slate-400">A/C REG</div>
                  <div className="text-sm font-extrabold text-emerald-300">
                    TC-DMA
                  </div>
                </div>
                <div className="rounded-lg border border-sky-400/40 bg-sky-500/10 p-2.5">
                  <div className="text-[9px] text-slate-400">WORK ORDER</div>
                  <div className="text-sm font-extrabold text-sky-300">
                    WO-260311
                  </div>
                </div>
              </div>

              <div className="mt-3 rounded-lg border border-slate-800 bg-slate-950/70 p-2.5 text-[11px] leading-relaxed text-slate-300">
                #4 MAIN WHEEL ASSEMBLY REPLACED IAW AMM 32-41-11.
              </div>
            </div>
          </div>
        </div>

        {/* Sağ: Net ve Kısa Açıklama */}
        <div className="space-y-4 lg:col-span-6">
          <div className="inline-flex items-center gap-1.5 rounded-full bg-sky-500/15 px-3 py-1 text-xs font-bold text-sky-600 dark:text-sky-400">
            <Sparkles className="h-3.5 w-3.5" />
            <span>Yapay Zeka Destekli Görev Kartı Tarama</span>
          </div>

          <h3 className="text-2xl font-black tracking-tight text-[var(--text-primary)] sm:text-3xl">
            Görev Kartını Çekin, Alanlar Otomatik Dolsun
          </h3>

          <p className="text-sm leading-relaxed text-[var(--text-secondary)] sm:text-base">
            Görev kartının fotoğrafını çektiğinizde uçak tescili, tarih, ATA
            bölümü ve iş emri numarası otomatik okunarak ilgili alanlara
            yerleştirilir.
          </p>

          <div className="grid gap-2.5 sm:grid-cols-3">
            {DETECTED_SUMMARY.map((item) => (
              <div
                key={item.label}
                className="rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-main)] p-3"
              >
                <div className="flex items-center gap-1 text-[11px] font-semibold text-[var(--text-muted)]">
                  <CheckCircle2 className="h-3.5 w-3.5 text-emerald-500" />
                  <span>{item.label}</span>
                </div>
                <div className="mt-1 font-mono-tech text-xs font-extrabold text-[var(--text-primary)]">
                  {item.value}
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
