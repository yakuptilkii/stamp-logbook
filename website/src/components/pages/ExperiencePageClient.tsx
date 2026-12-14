'use client';

import React from 'react';
import {
  Archive,
  Camera,
  CheckCircle2,
  Download,
  FileSpreadsheet,
  FolderPlus,
  Layers,
} from 'lucide-react';
import { PhoneFrame } from '@/components/ui/PhoneFrame';
import { CareerScorecardShowcase } from '@/components/simulators/Report5Showcases';
import { useAppUI } from '@/components/layout/ThemeProvider';

export function ExperiencePageClient() {
  const { openDownloadModal } = useAppUI();

  return (
    <div className="space-y-20 pb-20 sm:space-y-24 sm:pb-24">
      {/* HERO */}
      <section className="hangar-grid-bg border-b border-[var(--border-subtle)] py-14 sm:py-20">
        <div className="mx-auto grid max-w-7xl items-center gap-12 px-4 sm:px-6 lg:grid-cols-12 lg:px-8">
          <div className="space-y-5 lg:col-span-7">
            <span className="inline-block rounded-full bg-emerald-500/15 px-3.5 py-1 font-mono-tech text-xs font-extrabold text-emerald-500">
              EXPERIENCE MODÜLÜ
            </span>
            <h1 className="text-3xl font-black tracking-tight text-[var(--text-primary)] sm:text-5xl">
              Tüm Bakım Geçmişiniz Tek Arşivde.
            </h1>
            <p className="max-w-xl text-base leading-relaxed text-[var(--text-secondary)] sm:text-lg">
              Önceki yıllara ait Excel kayıtlarınızı kolayca içe aktarın,
              katalog dışı ek görevlerinizi kaydedin ve fotoğraflar dahil tam{' '}
              <code className="font-mono-tech">.zip</code> yedeği oluşturun.
            </p>
            <button
              type="button"
              onClick={openDownloadModal}
              className="inline-flex items-center gap-2 rounded-2xl bg-emerald-600 px-6 py-3.5 text-sm font-extrabold text-white shadow-lg shadow-emerald-600/25 transition hover:bg-emerald-500"
            >
              <Download className="h-4 w-4" />
              <span>Uygulamayı İndir</span>
            </button>
          </div>

          {/* Sade Mobil Deneyim Listesi Görünümü */}
          <div className="lg:col-span-5">
            <PhoneFrame>
              <div className="space-y-3">
                <div className="font-mono-tech text-[10px] font-extrabold uppercase tracking-wider text-emerald-500">
                  BU HAFTA
                </div>

                <div className="rounded-xl border border-emerald-500/40 bg-[var(--bg-surface)] p-3">
                  <div className="flex items-center justify-between font-mono-tech text-[10px] font-bold">
                    <span className="text-sky-500">ATA 32 · TC-JNA</span>
                    <span className="text-[var(--text-muted)]">26.11.2026</span>
                  </div>
                  <div className="mt-1 text-xs font-extrabold text-[var(--text-primary)]">
                    #4 Main Wheel Assembly Replacement
                  </div>
                  <div className="mt-2 flex items-center gap-2 rounded-lg border border-[var(--border-subtle)] bg-[var(--bg-main)] p-2">
                    <Camera className="h-4 w-4 shrink-0 text-sky-500" />
                    <span className="truncate font-mono-tech text-[10px] font-semibold text-[var(--text-secondary)]">
                      taskcard_32_tcjna.jpg · Cihaz içi arşiv
                    </span>
                  </div>
                </div>

                <div className="font-mono-tech text-[10px] font-extrabold uppercase tracking-wider text-[var(--text-muted)]">
                  BU AY
                </div>

                <div className="rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-3">
                  <div className="flex items-center justify-between font-mono-tech text-[10px] font-bold">
                    <span className="text-sky-500">ATA 21 · TC-DMA</span>
                    <span className="text-[var(--text-muted)]">14.11.2026</span>
                  </div>
                  <div className="mt-1 text-xs font-extrabold text-[var(--text-primary)]">
                    Pack 1 Flow Control Valve Inspection
                  </div>
                </div>
              </div>
            </PhoneFrame>
          </div>
        </div>
      </section>

      {/* TEK SAYFALIK DENEYİM KARNESİ */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <CareerScorecardShowcase />
      </section>

      {/* SADE 2 ADIMLI AKILLI EXCEL İÇE AKTARMA ÖZETİ */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 sm:p-10">
          <div className="max-w-2xl">
            <span className="font-mono-tech text-xs font-bold text-emerald-500">
              AKILLI EXCEL İÇE AKTARMA
            </span>
            <h2 className="mt-1 text-2xl font-black text-[var(--text-primary)] sm:text-3xl">
              Mevcut Excel Kayıtlarınızı İki Adımda Taşıyın
            </h2>
          </div>

          <div className="mt-8 grid gap-6 md:grid-cols-2">
            <div className="rounded-2xl border border-[var(--border-subtle)] bg-[var(--bg-main)] p-6">
              <div className="inline-flex items-center gap-2 font-mono-tech text-xs font-extrabold text-sky-500">
                <FileSpreadsheet className="h-4 w-4" />
                <span>ADIM 1 · OTOMATİK AKTARIM</span>
              </div>
              <h3 className="mt-2 text-lg font-extrabold text-[var(--text-primary)]">
                Yüzlerce Satırlık Excel Dosyasını Tek Seferde Yükleyin
              </h3>
              <p className="mt-1.5 text-sm leading-relaxed text-[var(--text-secondary)]">
                Farklı tarih biçimleri, istasyon, uçak tipi, tescil ve
                onaylayıcı sütunları otomatik tanınarak Experience arşivinize
                eksiksiz aktarılır.
              </p>
            </div>

            <div className="rounded-2xl border border-emerald-500/30 bg-emerald-500/5 p-6">
              <div className="inline-flex items-center gap-2 font-mono-tech text-xs font-extrabold text-emerald-500">
                <CheckCircle2 className="h-4 w-4" />
                <span>ADIM 2 · KONTROLLÜ EŞLEŞTİRME</span>
              </div>
              <h3 className="mt-2 text-lg font-extrabold text-[var(--text-primary)]">
                Katalogla Eşleşen Görevleri Onaylayarak Deftere İşleyin
              </h3>
              <p className="mt-1.5 text-sm leading-relaxed text-[var(--text-secondary)]">
                Serbest metin olarak yazılmış iş açıklamaları resmi B1 ve B2
                katalog maddeleriyle eşleştirilir; yalnızca onayladığınız
                kayıtlar Logbook modülüne eklenir.
              </p>
            </div>
          </div>
        </div>
      </section>

      {/* DİĞER 3 ÖZELLİK KARTI */}
      <section className="mx-auto grid max-w-7xl gap-6 px-4 sm:px-6 md:grid-cols-3 lg:px-8">
        <div className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6">
          <div className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-sky-500/15 text-sky-500">
            <Layers className="h-5 w-5" />
          </div>
          <h3 className="mt-4 text-lg font-black text-[var(--text-primary)]">
            Kronolojik Bakım Arşivi
          </h3>
          <p className="mt-2 text-sm leading-relaxed text-[var(--text-secondary)]">
            Bugün, Bu Hafta, Bu Ay ve Daha Eski başlıkları altında tüm
            kayıtlarınıza uçak tipi, ATA bölümü veya tescil filtresiyle hızla
            ulaşın.
          </p>
        </div>

        <div className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6">
          <div className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-emerald-500/15 text-emerald-500">
            <FolderPlus className="h-5 w-5" />
          </div>
          <h3 className="mt-4 text-lg font-black text-[var(--text-primary)]">
            Katalog Dışı Ek Görevler
          </h3>
          <p className="mt-2 text-sm leading-relaxed text-[var(--text-secondary)]">
            Standart katalogda yer almayan özel bakım işlemlerini ilgili ATA
            bölümü altında kaydedin; dışa aktarımda Excel dosyasındaki{' '}
            <em>Additional Tasks</em> sayfasına otomatik eklensin.
          </p>
        </div>

        <div className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6">
          <div className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-amber-500/15 text-amber-500">
            <Archive className="h-5 w-5" />
          </div>
          <h3 className="mt-4 text-lg font-black text-[var(--text-primary)]">
            Görev Kartı Fotoğrafları ve .zip Yedeği
          </h3>
          <p className="mt-2 text-sm leading-relaxed text-[var(--text-secondary)]">
            Her kayda 3 adede kadar görev kartı fotoğrafı ekleyin. Görseller
            telefon galerinizde karışıklık yaratmaz; dilediğiniz an
            fotoğraflarla birlikte tam <code className="font-mono-tech">.zip</code>{' '}
            yedeği alabilirsiniz.
          </p>
        </div>
      </section>
    </div>
  );
}
