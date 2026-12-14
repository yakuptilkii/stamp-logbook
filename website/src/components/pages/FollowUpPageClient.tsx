'use client';

import React from 'react';
import {
  AlertTriangle,
  BellRing,
  Download,
  EyeOff,
  FileText,
  FolderKanban,
  Search,
  Zap,
} from 'lucide-react';
import { PhoneFrame } from '@/components/ui/PhoneFrame';
import { TailMemoryShowcase } from '@/components/simulators/Report5Showcases';
import { useAppUI } from '@/components/layout/ThemeProvider';

const TABS_OVERVIEW = [
  {
    icon: FileText,
    name: 'Notlar',
    desc: 'Vardiya içinde hızla not almanız için sadeleştirilmiş liste görünümü ve tek dokunuşla yeni not ekleme imkanı.',
  },
  {
    icon: AlertTriangle,
    name: 'Arızalar',
    desc: 'Belirti, uygulanan bakım adımları ve kalıcı çözüm alanlarıyla yapılandırılmış detaylı arıza kayıtları.',
  },
  {
    icon: FolderKanban,
    name: 'Bölümler',
    desc: 'Tüm saha notlarınızı ve arıza kayıtlarınızı ilgili ATA bölümü başlıkları altında bir arada gösteren düzenli görünüm.',
  },
  {
    icon: Search,
    name: 'Ara',
    desc: 'Geçmişte kaydettiğiniz arıza belirtisini, parça numarasını veya çözüm adımlarını saniyeler içinde bulmanızı sağlayan hızlı arama.',
  },
];

export function FollowUpPageClient() {
  const { openDownloadModal } = useAppUI();

  return (
    <div className="space-y-20 pb-20 sm:space-y-24 sm:pb-24">
      {/* HERO */}
      <section className="hangar-grid-bg border-b border-[var(--border-subtle)] py-14 sm:py-20">
        <div className="mx-auto grid max-w-7xl items-center gap-12 px-4 sm:px-6 lg:grid-cols-12 lg:px-8">
          <div className="space-y-5 lg:col-span-7">
            <span className="inline-block rounded-full bg-amber-500/15 px-3.5 py-1 font-mono-tech text-xs font-extrabold text-amber-500">
              FOLLOW-UP MODÜLÜ
            </span>
            <h1 className="text-3xl font-black tracking-tight text-[var(--text-primary)] sm:text-5xl">
              Saha Notlarınız ve Arıza Çözümleriniz Kaybolmasın.
            </h1>
            <p className="max-w-xl text-base leading-relaxed text-[var(--text-secondary)] sm:text-lg">
              Vardiya sırasında aldığınız pratik notları ve tekrar eden arıza
              çözümlerini ATA bölümlerine göre düzenleyerek kişisel teknik
              arşivinizi oluşturun.
            </p>
            <button
              type="button"
              onClick={openDownloadModal}
              className="inline-flex items-center gap-2 rounded-2xl bg-amber-500 px-6 py-3.5 text-sm font-extrabold text-slate-950 shadow-lg shadow-amber-500/20 transition hover:bg-amber-400"
            >
              <Download className="h-4 w-4" />
              <span>Uygulamayı İndir</span>
            </button>
          </div>

          {/* Sade Statik Follow-Up Ekran Görünümü */}
          <div className="lg:col-span-5">
            <PhoneFrame>
              <div className="space-y-3">
                <div className="grid grid-cols-4 gap-1 rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-1 text-center text-[10px] font-extrabold">
                  <span className="rounded-lg bg-amber-500 py-1.5 text-slate-950">
                    Notlar
                  </span>
                  <span className="py-1.5 text-[var(--text-secondary)]">
                    Arızalar
                  </span>
                  <span className="py-1.5 text-[var(--text-secondary)]">
                    Bölümler
                  </span>
                  <span className="py-1.5 text-[var(--text-secondary)]">
                    Ara
                  </span>
                </div>

                <div className="rounded-xl border border-amber-500/40 bg-[var(--bg-surface)] p-3">
                  <div className="flex justify-between font-mono-tech text-[10px] font-bold">
                    <span className="text-amber-500">ATA 21 · ARIZA ÇÖZÜMÜ</span>
                    <span className="text-[var(--text-muted)]">A320</span>
                  </div>
                  <div className="mt-1 font-mono-tech text-xs font-extrabold text-[var(--text-primary)]">
                    AIR PACK 1 FAULT
                  </div>
                  <p className="mt-1 text-[11px] text-[var(--text-secondary)]">
                    Flow Control Valve contası değiştirildi, BITE test OK.
                  </p>
                </div>

                <div className="rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-3">
                  <div className="flex justify-between font-mono-tech text-[10px] font-bold">
                    <span className="text-sky-500">ATA 32 · HIZLI NOT</span>
                    <span className="text-[var(--text-muted)]">B737-800</span>
                  </div>
                  <div className="mt-1 text-xs font-extrabold text-[var(--text-primary)]">
                    MLG Shock Strut Servis Notu
                  </div>
                  <p className="mt-1 text-[11px] text-[var(--text-secondary)]">
                    Vardiya değişiminde X boyutu ölçülerek azot basıncı teyit edilmeli.
                  </p>
                </div>
              </div>
            </PhoneFrame>
          </div>
        </div>
      </section>

      {/* UÇAK HAFIZASI (TAIL MEMORY) */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <TailMemoryShowcase />
      </section>

      {/* 4 SEKME MİMARİSİ */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="max-w-2xl">
          <span className="font-mono-tech text-xs font-bold text-amber-500">
            DÜZENLİ DÖRT SEKME YAPISI
          </span>
          <h2 className="mt-1 text-2xl font-black text-[var(--text-primary)] sm:text-3xl">
            Hızlı Notlar ile Arıza Kayıtları Birbirine Karışmaz
          </h2>
        </div>

        <div className="mt-8 grid gap-6 sm:grid-cols-2 lg:grid-cols-4">
          {TABS_OVERVIEW.map((tab) => {
            const Icon = tab.icon;
            return (
              <div
                key={tab.name}
                className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6"
              >
                <div className="inline-flex h-10 w-10 items-center justify-center rounded-2xl bg-amber-500/15 text-amber-500">
                  <Icon className="h-5 w-5" />
                </div>
                <h3 className="mt-4 text-lg font-black text-[var(--text-primary)]">
                  {tab.name}
                </h3>
                <p className="mt-1.5 text-sm leading-relaxed text-[var(--text-secondary)]">
                  {tab.desc}
                </p>
              </div>
            );
          })}
        </div>
      </section>

      {/* EK KOLAYLIKLAR */}
      <section className="mx-auto grid max-w-7xl gap-6 px-4 sm:px-6 md:grid-cols-3 lg:px-8">
        <div className="rounded-3xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-6">
          <Zap className="h-5 w-5 text-sky-500" />
          <h3 className="mt-3 text-base font-extrabold text-[var(--text-primary)]">
            Üç Alanla Hızlı Kayıt
          </h3>
          <p className="mt-1.5 text-sm leading-relaxed text-[var(--text-secondary)]">
            Yalnızca ATA bölümü, alt başlık ve not alanlarını doldurarak birkaç
            saniye içinde yeni kayıt oluşturun.
          </p>
        </div>

        <div className="rounded-3xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-6">
          <BellRing className="h-5 w-5 text-amber-500" />
          <h3 className="mt-3 text-base font-extrabold text-[var(--text-primary)]">
            Takip Tarihi Hatırlatıcısı
          </h3>
          <p className="mt-1.5 text-sm leading-relaxed text-[var(--text-secondary)]">
            İzlemeye aldığınız arızalar için kontrol tarihi belirleyin; zamanı
            geldiğinde cihazınızdan hatırlatma bildirimi alın.
          </p>
        </div>

        <div className="rounded-3xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-6">
          <EyeOff className="h-5 w-5 text-emerald-500" />
          <h3 className="mt-3 text-base font-extrabold text-[var(--text-primary)]">
            Tescil Gizleyerek Paylaşım
          </h3>
          <p className="mt-1.5 text-sm leading-relaxed text-[var(--text-secondary)]">
            PDF veya Excel çıktısı alırken uçak tescil numaralarını (TC-...) tek
            seçimle otomatik gizleyerek güvenle paylaşın.
          </p>
        </div>
      </section>
    </div>
  );
}
