'use client';

import React from 'react';
import { motion } from 'framer-motion';
import { CheckCircle2 } from 'lucide-react';
import { PhoneFrame } from '@/components/ui/PhoneFrame';

const CHAPTERS = [
  { code: 'ATA 32', name: 'Landing Gear', done: 19, total: 28, pct: 68 },
  { code: 'ATA 21', name: 'Air Conditioning', done: 11, total: 18, pct: 61 },
  { code: 'ATA 29', name: 'Hydraulic Power', done: 9, total: 16, pct: 56 },
];

export function HeroPhoneShowcase() {
  const ringPct = 53;
  const circumference = 2 * Math.PI * 34;

  return (
    <motion.div
      initial={{ opacity: 0, y: 16 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.5 }}
      className="relative"
    >
      <div className="pointer-events-none absolute -inset-4 -z-10 rounded-full bg-sky-500/15 blur-3xl" />

      <PhoneFrame>
        {/* Genel İlerleme Özeti */}
        <div className="flex items-center gap-3.5 rounded-2xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-3.5">
          <div className="relative flex h-20 w-20 shrink-0 items-center justify-center">
            <svg className="h-20 w-20 -rotate-90" viewBox="0 0 80 80">
              <circle
                cx="40"
                cy="40"
                r="34"
                strokeWidth="7"
                className="fill-none stroke-slate-200 dark:stroke-slate-800"
              />
              <circle
                cx="40"
                cy="40"
                r="34"
                strokeWidth="7"
                strokeLinecap="round"
                className="fill-none stroke-sky-500"
                style={{
                  strokeDasharray: circumference,
                  strokeDashoffset:
                    circumference - (ringPct / 100) * circumference,
                }}
              />
            </svg>
            <span className="absolute font-mono-tech text-sm font-extrabold text-[var(--text-primary)]">
              %{ringPct}
            </span>
          </div>

          <div className="min-w-0 flex-1">
            <div className="text-xs font-extrabold text-[var(--text-primary)]">
              B1.1 Görev Kataloğu
            </div>
            <div className="mt-0.5 font-mono-tech text-[11px] font-bold text-sky-600 dark:text-sky-400">
              234 / 441 Görev Tamamlandı
            </div>
            <div className="mt-1.5 inline-flex items-center gap-1 rounded-md bg-emerald-500/15 px-2 py-0.5 text-[10px] font-bold text-emerald-600 dark:text-emerald-400">
              <CheckCircle2 className="h-3 w-3" />
              <span>Excel Çıktısına Hazır</span>
            </div>
          </div>
        </div>

        {/* Bölüm İlerleme Satırları */}
        <div className="mt-3 space-y-2">
          {CHAPTERS.map((ch) => (
            <div
              key={ch.code}
              className="rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-2.5"
            >
              <div className="flex items-center justify-between text-[11px]">
                <span className="font-mono-tech font-bold text-[var(--text-primary)]">
                  <span className="text-sky-500">{ch.code}</span> · {ch.name}
                </span>
                <span className="font-mono-tech text-[10px] font-bold text-[var(--text-secondary)]">
                  {ch.done}/{ch.total}
                </span>
              </div>
              <div className="mt-1.5 h-1.5 overflow-hidden rounded-full bg-slate-200 dark:bg-slate-800">
                <div
                  className="h-full rounded-full bg-sky-500"
                  style={{ width: `${ch.pct}%` }}
                />
              </div>
            </div>
          ))}
        </div>

        {/* Son Kayıt Önizlemesi */}
        <div className="mt-3 rounded-xl border border-emerald-500/35 bg-emerald-500/10 px-3 py-2.5 font-mono-tech text-[10px]">
          <div className="font-bold text-emerald-600 dark:text-emerald-400">
            Son Kayıt · IST · TC-JNA
          </div>
          <div className="mt-0.5 truncate text-[var(--text-primary)] font-semibold">
            Main Wheel Assembly Replacement
          </div>
        </div>
      </PhoneFrame>
    </motion.div>
  );
}
