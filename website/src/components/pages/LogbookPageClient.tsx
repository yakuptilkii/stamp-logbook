'use client';

import React from 'react';
import {
  CheckCircle2,
  Download,
  FileSpreadsheet,
  Layers,
  Search,
  TrendingUp,
} from 'lucide-react';
import { PhoneFrame } from '@/components/ui/PhoneFrame';
import { PreAuditShowcase } from '@/components/simulators/Report5Showcases';
import { useAppUI } from '@/components/layout/ThemeProvider';

const LOGBOOK_FEATURES = [
  {
    icon: Search,
    title: 'Kapsamlı B1 ve B2 Görev Kataloğu',
    desc: 'B1 lisansı için 46 ATA bölümü ve 441 görev maddesi düzenli başlıklar altında yer alır. Türkçe ve İngilizce arama desteğiyle ilgili görevi anında bulabilirsiniz.',
  },
  {
    icon: Layers,
    title: 'Aktif ve Pasif Kayıt Yönetimi',
    desc: 'Aynı görevi farklı tarihlerde tekrar uyguladığınızda eski kayıtlarınız silinmez; tamamlanma oranına ve Excel çıktısına yalnızca seçtiğiniz aktif kayıt yansıtılır.',
  },
  {
    icon: TrendingUp,
    title: 'Tamamlanma Oranı ve Eksik Bölüm Rehberi',
    desc: 'Genel ilerleme yüzdesini, bölüm bazlı dağılımı ve tamamlamanız gereken öncelikli ATA bölümlerini tek ekrandan izleyin.',
  },
  {
    icon: FileSpreadsheet,
    title: 'İki Farklı Resmi Excel Çıktısı',
    desc: 'İster kapak ve imza sayfaları hazır tam OJT defterini, ister yalnızca tamamlanan görevleri içeren özet Excel tablosunu tek dokunuşla dışa aktarın.',
  },
];

export function LogbookPageClient() {
  const { openDownloadModal } = useAppUI();

  return (
    <div className="space-y-20 pb-20 sm:space-y-24 sm:pb-24">
      {/* HERO */}
      <section className="hangar-grid-bg border-b border-[var(--border-subtle)] py-14 sm:py-20">
        <div className="mx-auto grid max-w-7xl items-center gap-12 px-4 sm:px-6 lg:grid-cols-12 lg:px-8">
          <div className="space-y-5 lg:col-span-7">
            <span className="inline-block rounded-full bg-sky-500/15 px-3.5 py-1 font-mono-tech text-xs font-extrabold text-sky-500">
              LOGBOOK MODÜLÜ
            </span>
            <h1 className="text-3xl font-black tracking-tight text-[var(--text-primary)] sm:text-5xl">
              Bakım Yaptıkça Defteriniz Düzenle Dolsun.
            </h1>
            <p className="max-w-xl text-base leading-relaxed text-[var(--text-secondary)] sm:text-lg">
              Tek elle kullanıma uygun hızlı seçim alanlarıyla tamamladığınız
              bakımları saniyeler içinde kaydedin; katalog takibini ve tablo
              düzenini STAMP üstlensin.
            </p>
            <button
              type="button"
              onClick={openDownloadModal}
              className="inline-flex items-center gap-2 rounded-2xl bg-sky-600 px-6 py-3.5 text-sm font-extrabold text-white shadow-lg shadow-sky-600/25 transition hover:bg-sky-500"
            >
              <Download className="h-4 w-4" />
              <span>Uygulamayı İndir</span>
            </button>
          </div>

          {/* Sade Mobil Ekran Görünümü */}
          <div className="lg:col-span-5">
            <PhoneFrame>
              <div className="space-y-3">
                <div className="rounded-xl border border-sky-500/40 bg-sky-500/10 p-3">
                  <div className="font-mono-tech text-[10px] font-bold text-sky-500">
                    ATA 32 · #32-04
                  </div>
                  <div className="mt-0.5 text-xs font-extrabold text-[var(--text-primary)]">
                    Main Wheel Assembly Remove &amp; Install
                  </div>
                </div>

                <div className="rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-3 space-y-2.5">
                  <div className="text-[10px] font-extrabold uppercase text-[var(--text-muted)]">
                    Hızlı Seçim Alanları
                  </div>
                  <div className="flex flex-wrap gap-1.5 font-mono-tech text-[10px] font-bold">
                    <span className="rounded-md bg-sky-600 px-2.5 py-1 text-white">
                      IST ✓
                    </span>
                    <span className="rounded-md border border-[var(--border-strong)] px-2.5 py-1 text-[var(--text-secondary)]">
                      SAW
                    </span>
                    <span className="rounded-md bg-sky-600 px-2.5 py-1 text-white">
                      B737-800 ✓
                    </span>
                    <span className="rounded-md bg-emerald-600 px-2.5 py-1 text-white">
                      TC-JNA ✓
                    </span>
                  </div>
                  <div className="font-mono-tech text-[10px] font-semibold text-[var(--text-secondary)]">
                    Onaylayıcı: A. Kaya (B1.1)
                  </div>
                </div>

                <div className="flex items-center justify-between rounded-xl border border-emerald-500/35 bg-emerald-500/10 px-3 py-2.5 text-[11px] font-bold text-emerald-600 dark:text-emerald-400">
                  <span className="inline-flex items-center gap-1.5">
                    <CheckCircle2 className="h-4 w-4" />
                    Aktif Kayıt Olarak Eklendi
                  </span>
                  <span className="font-mono-tech text-[10px]">26.11.2026</span>
                </div>
              </div>
            </PhoneFrame>
          </div>
        </div>
      </section>

      {/* DEFTER DENETÇİSİ (PRE-AUDIT CHECK) */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <PreAuditShowcase />
      </section>

      {/* 4 TEMEL ÖZELLİK KARTI */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="grid gap-6 md:grid-cols-2">
          {LOGBOOK_FEATURES.map((feat) => {
            const Icon = feat.icon;
            return (
              <div
                key={feat.title}
                className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 sm:p-8"
              >
                <div className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-sky-500/15 text-sky-500">
                  <Icon className="h-5 w-5" />
                </div>
                <h2 className="mt-4 text-xl font-black text-[var(--text-primary)]">
                  {feat.title}
                </h2>
                <p className="mt-2 text-sm leading-relaxed text-[var(--text-secondary)]">
                  {feat.desc}
                </p>
              </div>
            );
          })}
        </div>
      </section>
    </div>
  );
}
