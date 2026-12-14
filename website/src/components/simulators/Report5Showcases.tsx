'use client';

import React, { useState } from 'react';
import Image from 'next/image';
import {
  AlertTriangle,
  Award,
  CheckCircle2,
  FileCheck2,
  Plane,
  ShieldCheck,
} from 'lucide-react';
import { PhoneFrame } from '@/components/ui/PhoneFrame';

export function PreAuditShowcase() {
  return (
    <div className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 shadow-sm sm:p-10">
      <div className="grid items-center gap-10 lg:grid-cols-12">
        <div className="space-y-4 lg:col-span-7">
          <div className="inline-flex items-center gap-1.5 rounded-full bg-sky-500/15 px-3 py-1 font-mono-tech text-xs font-extrabold text-sky-600 dark:text-sky-400">
            <FileCheck2 className="h-3.5 w-3.5" />
            <span>DEFTER DENETÇİSİ · PRE-AUDIT CHECK</span>
          </div>

          <h2 className="text-2xl font-black tracking-tight text-[var(--text-primary)] sm:text-3xl">
            Başvurudan Önce Hatalarınızı Yakalayın
          </h2>

          <p className="text-sm leading-relaxed text-[var(--text-secondary)] sm:text-base">
            SHGM veya kurum OJT tesliminden önce tüm aktif kayıtlarınız ve kapak
            bilgileriniz cihaz içinde taranır. Tespit edilen her bulguya
            dokunarak doğrudan ilgili kaydın düzenleme ekranına gidebilirsiniz.
          </p>

          <div className="grid gap-3 pt-2 sm:grid-cols-2">
            <div className="rounded-2xl border border-[var(--border-subtle)] bg-[var(--bg-main)] p-4">
              <div className="text-xs font-extrabold text-[var(--text-primary)]">
                Tarih ve İstasyon Tutarlılığı
              </div>
              <p className="mt-1 text-xs leading-relaxed text-[var(--text-secondary)]">
                Eğitim tarih aralığı dışındaki kayıtları ve aynı gün iki farklı
                istasyonda (ör. IST ve SAW) görünen çakışmaları yakalar.
              </p>
            </div>
            <div className="rounded-2xl border border-[var(--border-subtle)] bg-[var(--bg-main)] p-4">
              <div className="text-xs font-extrabold text-[var(--text-primary)]">
                Kapak ve Mükerrer Referans Kontrolü
              </div>
              <p className="mt-1 text-xs leading-relaxed text-[var(--text-secondary)]">
                Tekrarlanan iş emri numaralarını, boş kalan kapak alanlarını ve
                eksik zorunlu kayıt bilgilerini tek listede raporlar.
              </p>
            </div>
          </div>
        </div>

        <div className="lg:col-span-5">
          <PhoneFrame>
            <div className="space-y-2.5">
              {/* Hazırlık Skoru Kartı */}
              <div className="flex items-center gap-3 rounded-2xl border border-amber-500/35 bg-amber-500/10 p-3">
                <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-full border-4 border-amber-500 font-mono-tech text-xs font-black text-[var(--text-primary)]">
                  %95
                </div>
                <div className="min-w-0">
                  <div className="text-xs font-black text-[var(--text-primary)]">
                    Defterin %95 Hazır
                  </div>
                  <div className="mt-0.5 text-[10px] leading-snug text-[var(--text-secondary)]">
                    Teslim öncesi 2 kritik çakışmayı ve 1 kapak eksiğini düzelt.
                  </div>
                </div>
              </div>

              {/* Bulgular */}
              <div className="rounded-xl border border-rose-500/35 bg-[var(--bg-surface)] p-2.5">
                <div className="flex items-center justify-between text-[9.5px] font-extrabold">
                  <span className="rounded bg-rose-500/15 px-1.5 py-0.5 text-rose-500">
                    KRİTİK
                  </span>
                  <span className="text-sky-500">Kaydı Düzenle →</span>
                </div>
                <div className="mt-1 text-[11px] font-extrabold text-[var(--text-primary)]">
                  Aynı Gün Farklı İstasyon (IST / SAW)
                </div>
                <div className="mt-0.5 text-[10px] text-[var(--text-secondary)]">
                  14.10.2026 tarihinde iki farklı meydanda aktif kayıt var.
                </div>
              </div>

              <div className="rounded-xl border border-amber-500/35 bg-[var(--bg-surface)] p-2.5">
                <div className="flex items-center justify-between text-[9.5px] font-extrabold">
                  <span className="rounded bg-amber-500/15 px-1.5 py-0.5 text-amber-500">
                    UYARI
                  </span>
                  <span className="text-sky-500">Ayarlar →</span>
                </div>
                <div className="mt-1 text-[11px] font-extrabold text-[var(--text-primary)]">
                  Eksik Kapak Bilgisi (Onay No)
                </div>
              </div>

              <div className="flex items-center justify-center gap-1.5 rounded-xl border border-emerald-500/35 bg-emerald-500/10 py-2 text-[10.5px] font-extrabold text-emerald-600 dark:text-emerald-400">
                <CheckCircle2 className="h-3.5 w-3.5" />
                <span>Sorunlar giderildiğinde: Teslim için hazır ✓</span>
              </div>
            </div>
          </PhoneFrame>
        </div>
      </div>
    </div>
  );
}

const TAIL_RECORDS: Record<
  string,
  Array<{
    kind: 'ARIZA ÇÖZÜMÜ' | 'HIZLI NOT';
    ata: string;
    date: string;
    title: string;
    detail: string;
  }>
> = {
  'TC-JNA': [
    {
      kind: 'ARIZA ÇÖZÜMÜ',
      ata: 'ATA 32',
      date: '24.11.2026',
      title: 'LG Door Proximity Sensor Arızası',
      detail:
        'Geçen ay aynı hata sensör boşluk ayarı (rigging) ve BITE testi ile giderildi.',
    },
    {
      kind: 'HIZLI NOT',
      ata: 'ATA 29',
      date: '09.11.2026',
      title: 'Sarı Hidrolik Rezervuar Seviye Takibi',
      detail: 'Uçuş dönüşü basınçlandırma sonrası seviye normal aralıkta.',
    },
  ],
  'TC-DMA': [
    {
      kind: 'ARIZA ÇÖZÜMÜ',
      ata: 'ATA 21',
      date: '19.11.2026',
      title: 'Pack 1 Flow Control Valve Uyarısı',
      detail: 'Valf konnektör pimi temizlendi, fonksiyonel test başarılı.',
    },
    {
      kind: 'HIZLI NOT',
      ata: 'ATA 24',
      date: '02.11.2026',
      title: 'IDG Yağ Seviye Gözlemi',
      detail: 'Hat bakım kontrolünde filtre diferansiyel göstergesi normal.',
    },
  ],
};

export function TailMemoryShowcase() {
  const [selectedTail, setSelectedTail] = useState<'TC-JNA' | 'TC-DMA'>(
    'TC-JNA',
  );
  const items = TAIL_RECORDS[selectedTail];

  return (
    <div className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 shadow-sm sm:p-10">
      <div className="grid items-center gap-10 lg:grid-cols-12">
        <div className="space-y-4 lg:col-span-6">
          <div className="inline-flex items-center gap-1.5 rounded-full bg-amber-500/15 px-3 py-1 font-mono-tech text-xs font-extrabold text-amber-600 dark:text-amber-400">
            <Plane className="h-3.5 w-3.5" />
            <span>UÇAK HAFIZASI · TAIL MEMORY</span>
          </div>

          <h2 className="text-2xl font-black tracking-tight text-[var(--text-primary)] sm:text-3xl">
            Aynı Uçak Geldiğinde Geçmiş Çözümleriniz Anında Karşınızda
          </h2>

          <p className="text-sm leading-relaxed text-[var(--text-secondary)] sm:text-base">
            Hem arıza kayıtlarına hem de hızlı saha notlarına uçak tescili
            ekleyin. Hangara gelen uçağın tescilini seçtiğinizde o uçağa ait tüm
            geçmiş belirtiler, uygulanan çözümler ve notlar kronolojik akışta
            listelenir.
          </p>

          <div className="flex flex-wrap items-center gap-2 pt-2">
            <span className="text-xs font-bold text-[var(--text-muted)]">
              Örnek Tescil Seçin:
            </span>
            {(['TC-JNA', 'TC-DMA'] as const).map((tail) => {
              const active = selectedTail === tail;
              return (
                <button
                  key={tail}
                  type="button"
                  onClick={() => setSelectedTail(tail)}
                  className={`rounded-xl border px-3.5 py-2 font-mono-tech text-xs font-extrabold transition ${
                    active
                      ? 'border-amber-500 bg-amber-500 text-slate-950 shadow-sm'
                      : 'border-[var(--border-strong)] bg-[var(--bg-main)] text-[var(--text-primary)] hover:border-amber-500/50'
                  }`}
                >
                  {tail}
                </button>
              );
            })}
          </div>
        </div>

        <div className="lg:col-span-6">
          <div className="rounded-2xl border border-[var(--border-subtle)] bg-[var(--bg-main)] p-5">
            <div className="flex items-center justify-between border-b border-[var(--border-subtle)] pb-3">
              <div className="flex items-center gap-2">
                <Plane className="h-4 w-4 text-amber-500" />
                <span className="font-mono-tech text-sm font-black text-[var(--text-primary)]">
                  {selectedTail} · Kronolojik Uçak Hafızası
                </span>
              </div>
              <span className="font-mono-tech text-xs font-bold text-amber-500">
                {items.length} Kayıt
              </span>
            </div>

            <div className="mt-4 space-y-3">
              {items.map((rec) => (
                <div
                  key={rec.title}
                  className="rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-4"
                >
                  <div className="flex items-center justify-between font-mono-tech text-[11px] font-bold">
                    <span
                      className={
                        rec.kind === 'ARIZA ÇÖZÜMÜ'
                          ? 'text-amber-500'
                          : 'text-sky-500'
                      }
                    >
                      {rec.ata} · {rec.kind}
                    </span>
                    <span className="text-[var(--text-muted)]">{rec.date}</span>
                  </div>
                  <div className="mt-1 text-sm font-extrabold text-[var(--text-primary)]">
                    {rec.title}
                  </div>
                  <p className="mt-1 text-xs leading-relaxed text-[var(--text-secondary)]">
                    {rec.detail}
                  </p>
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

const TOP_ATA_BARS = [
  { code: 'ATA 32 · Landing Gear', count: 68, pct: 100 },
  { code: 'ATA 29 · Hydraulic Power', count: 52, pct: 76 },
  { code: 'ATA 21 · Air Conditioning', count: 44, pct: 65 },
  { code: 'ATA 24 · Electrical Power', count: 39, pct: 57 },
  { code: 'ATA 27 · Flight Controls', count: 31, pct: 46 },
];

export function CareerScorecardShowcase() {
  return (
    <div className="rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 shadow-sm sm:p-10">
      <div className="grid items-center gap-10 lg:grid-cols-12">
        {/* Sol Açıklama */}
        <div className="space-y-4 lg:col-span-5">
          <div className="inline-flex items-center gap-1.5 rounded-full bg-emerald-500/15 px-3 py-1 font-mono-tech text-xs font-extrabold text-emerald-600 dark:text-emerald-400">
            <Award className="h-3.5 w-3.5" />
            <span>DENEYİM KARNESİ · KARİYER ÖZETİ</span>
          </div>

          <h2 className="text-2xl font-black tracking-tight text-[var(--text-primary)] sm:text-3xl">
            Tek Sayfalık Deneyim Karnesi ile Tecrübenizi Sunun
          </h2>

          <p className="text-sm leading-relaxed text-[var(--text-secondary)] sm:text-base">
            Ayarlar ekranından tek dokunuşla Experience verilerinizi iş
            görüşmelerinde veya CV ekinde paylaşabileceğiniz A4 PDF ya da PNG
            kariyer özetine dönüştürün.
          </p>

          <div className="flex items-start gap-2.5 rounded-2xl border border-emerald-500/25 bg-emerald-500/10 p-3.5 text-xs leading-relaxed text-[var(--text-primary)]">
            <ShieldCheck className="mt-0.5 h-4 w-4 shrink-0 text-emerald-500" />
            <span>
              <strong>Gizlilik Koruması:</strong> Kurum içi hassas iş emri
              referansları ve onaylayıcı isimleri karneye yazılmaz; yalnızca
              istatistiksel yetkinlik dağılımınız paylaşılır.
            </span>
          </div>
        </div>

        {/* Sağ A4 Tek Sayfa Karne Önizlemesi */}
        <div className="lg:col-span-7">
          <div className="mx-auto max-w-lg overflow-hidden rounded-2xl border border-slate-300 bg-white text-slate-900 shadow-xl">
            {/* A4 Üst Başlık */}
            <div className="flex items-center justify-between border-b-4 border-sky-600 bg-[#0F172A] px-5 py-4 text-white">
              <div className="flex items-center gap-3">
                <Image
                  src="/stamp-logo.png"
                  alt="STAMP Logo"
                  width={42}
                  height={42}
                  className="rounded-lg border border-sky-400/40"
                />
                <div>
                  <div className="font-mono-tech text-[10px] font-bold tracking-wider text-sky-400">
                    STAMP · DENEYİM KARNESİ
                  </div>
                  <div className="text-base font-black">Ahmet Yılmaz</div>
                  <div className="text-[11px] text-slate-400">
                    03.2024 – 11.2026
                  </div>
                </div>
              </div>
              <span className="rounded-lg bg-sky-600 px-3 py-1.5 font-mono-tech text-xs font-black">
                B1.1
              </span>
            </div>

            {/* KPI Satırı */}
            <div className="p-5 space-y-4">
              <div className="grid grid-cols-4 gap-2 text-center">
                <div className="rounded-xl border border-slate-200 bg-slate-50 p-2.5">
                  <div className="font-mono-tech text-lg font-black text-sky-600">
                    318
                  </div>
                  <div className="text-[10px] font-bold text-slate-600">
                    Kayıtlı İş
                  </div>
                </div>
                <div className="rounded-xl border border-slate-200 bg-slate-50 p-2.5">
                  <div className="font-mono-tech text-lg font-black text-slate-900">
                    4
                  </div>
                  <div className="text-[10px] font-bold text-slate-600">
                    Uçak Tipi
                  </div>
                </div>
                <div className="rounded-xl border border-slate-200 bg-slate-50 p-2.5">
                  <div className="font-mono-tech text-lg font-black text-slate-900">
                    29
                  </div>
                  <div className="text-[10px] font-bold text-slate-600">
                    Farklı Tescil
                  </div>
                </div>
                <div className="rounded-xl border border-slate-200 bg-slate-50 p-2.5">
                  <div className="font-mono-tech text-lg font-black text-emerald-600">
                    24
                  </div>
                  <div className="text-[10px] font-bold text-slate-600">
                    Aktif Chapter
                  </div>
                </div>
              </div>

              {/* Uçak Tipi Etiketleri */}
              <div>
                <div className="text-xs font-black text-slate-900">
                  Çalışılan Uçak Tipleri Dağılımı
                </div>
                <div className="mt-2 flex flex-wrap gap-1.5 font-mono-tech text-[11px] font-bold">
                  <span className="rounded-md border border-slate-200 bg-slate-100 px-2.5 py-1">
                    B737-800 · %46
                  </span>
                  <span className="rounded-md border border-slate-200 bg-slate-100 px-2.5 py-1">
                    A320-200 · %31
                  </span>
                  <span className="rounded-md border border-slate-200 bg-slate-100 px-2.5 py-1">
                    A321neo · %15
                  </span>
                  <span className="rounded-md border border-slate-200 bg-slate-100 px-2.5 py-1">
                    B777-300ER · %8
                  </span>
                </div>
              </div>

              {/* İlk 5 ATA Chapter Grafiği */}
              <div>
                <div className="text-xs font-black text-slate-900">
                  En Yoğun Deneyim Kazanılan İlk 5 ATA Bölümü
                </div>
                <div className="mt-2 space-y-2">
                  {TOP_ATA_BARS.map((bar) => (
                    <div key={bar.code}>
                      <div className="flex justify-between text-[11px] font-bold text-slate-700">
                        <span>{bar.code}</span>
                        <span className="font-mono-tech text-sky-600">
                          {bar.count} iş
                        </span>
                      </div>
                      <div className="mt-1 h-1.5 overflow-hidden rounded-full bg-slate-200">
                        <div
                          className="h-full rounded-full bg-sky-600"
                          style={{ width: `${bar.pct}%` }}
                        />
                      </div>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
