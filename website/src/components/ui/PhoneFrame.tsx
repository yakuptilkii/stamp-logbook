'use client';

import React, { useEffect, useRef, useState } from 'react';
import Image from 'next/image';
import { useInView } from 'framer-motion';
import { BatteryCharging, Settings, Wifi } from 'lucide-react';

interface PhoneFrameProps {
  children: React.ReactNode;
  badgeCode?: 'B1' | 'B2';
  className?: string;
}

export function PhoneFrame({
  children,
  badgeCode = 'B1',
  className = '',
}: PhoneFrameProps) {
  return (
    <div className={`relative mx-auto w-full max-w-[340px] ${className}`}>
      <div className="overflow-hidden rounded-[2.25rem] border-[6px] border-slate-800 bg-[var(--bg-main)] shadow-2xl ring-1 ring-white/10">
        {/* Mobil Durum Çubuğu */}
        <div className="flex items-center justify-between bg-[#0F172A] px-5 pb-1.5 pt-2.5 text-[11px] font-bold text-slate-200">
          <span className="font-mono-tech">09:41</span>
          <div className="h-3.5 w-20 rounded-full bg-slate-950/90" />
          <div className="flex items-center gap-1.5 text-slate-300">
            <Wifi className="h-3 w-3" />
            <BatteryCharging className="h-3.5 w-3.5 text-emerald-400" />
          </div>
        </div>

        {/* Uygulama Üst Çubuğu */}
        <div className="flex items-center justify-between border-b border-slate-800 bg-[#0F172A] px-4 py-2.5 text-white">
          <div className="flex items-center gap-2">
            <Image
              src="/stamp-logo.png"
              alt="STAMP"
              width={26}
              height={26}
              className="rounded-md border border-sky-400/50"
            />
            <div className="leading-none">
              <div className="text-xs font-black tracking-widest">STAMP</div>
              <div className="mt-0.5 text-[7.5px] font-bold tracking-wider text-slate-400">
                LOGBOOK TRACKER
              </div>
            </div>
          </div>

          <span className="rounded-md border border-white/20 bg-sky-600 px-2 py-0.5 font-mono-tech text-[11px] font-extrabold text-white">
            {badgeCode}
          </span>

          <Settings className="h-4 w-4 text-slate-400" />
        </div>

        {/* Ekran İçeriği */}
        <div className="bg-[var(--bg-main)] p-4 text-[var(--text-primary)]">
          {children}
        </div>

        {/* Alt Çizgi */}
        <div className="flex justify-center bg-[var(--bg-main)] pb-2.5 pt-1">
          <div className="h-1 w-24 rounded-full bg-slate-400/40 dark:bg-slate-600/60" />
        </div>
      </div>
    </div>
  );
}

export function AnimatedCounter({
  target,
  prefix = '',
  suffix = '',
  durationMs = 950,
}: {
  target: number;
  prefix?: string;
  suffix?: string;
  durationMs?: number;
}) {
  const ref = useRef<HTMLSpanElement | null>(null);
  const inView = useInView(ref, { once: true, margin: '-40px' });
  const [value, setValue] = useState(0);

  useEffect(() => {
    if (!inView) return;
    let startTime: number | null = null;
    let rafId = 0;

    const tick = (now: number) => {
      if (startTime === null) startTime = now;
      const elapsed = now - startTime;
      const progress = Math.min(1, elapsed / durationMs);
      const eased = 1 - Math.pow(1 - progress, 3);
      setValue(Math.round(eased * target));
      if (progress < 1) {
        rafId = requestAnimationFrame(tick);
      }
    };

    rafId = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(rafId);
  }, [inView, target, durationMs]);

  return (
    <span ref={ref} className="font-mono-tech">
      {prefix}
      {value}
      {suffix}
    </span>
  );
}
