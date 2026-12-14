'use client';

import React from 'react';
import Link from 'next/link';
import {
  ArrowRight,
  BookOpen,
  Briefcase,
  CheckCircle2,
  ClipboardList,
  Clock,
  Download,
  FileSpreadsheet,
  Lock,
  ShieldCheck,
  Sparkles,
  Target,
} from 'lucide-react';
import { useAppUI } from '@/components/layout/ThemeProvider';
import { HeroPhoneShowcase } from '@/components/simulators/HeroPhoneShowcase';
import { AiScanShowcase } from '@/components/simulators/AiScanShowcase';
import {
  CareerScorecardShowcase,
  PreAuditShowcase,
} from '@/components/simulators/Report5Showcases';
import { AnimatedCounter } from '@/components/ui/PhoneFrame';

const VALUE_CARDS = [
  {
    icon: Clock,
    title: 'İş Başında Hızlı Kayıt',
    desc: 'Vardiya sonunu beklemeden istasyon, uçak tipi, tescil ve onaylayıcı bilgilerini hazır seçimlerle saniyeler içinde kaydedin.',
  },
  {
    icon: Target,
    title: 'Eksik ATA Bölümlerini Anlık Takip',
    desc: 'Yüzlerce satır arasında kaybolmayın; genel tamamlanma oranınızı ve öncelik vermeniz gereken ATA bölümlerini tek ekranda görün.',
  },
  {
    icon: FileSpreadsheet,
    title: 'Hazır Resmi Excel Çıktısı',
    desc: 'Satır kayması veya formül bozulması yaşamadan, kapak ve imza alanları hazır OJT defterinizi (.xlsx) anında oluşturun.',
  },
];

export function HomeClientPage() {
  const { openDownloadModal } = useAppUI();

  return (
    <div className="space-y-20 pb-20 sm:space-y-24 sm:pb-24">
      {/* 1. HERO */}
      <section className="hangar-grid-bg relative overflow-hidden border-b border-[var(--border-subtle)] pt-10 pb-16 sm:pt-16 sm:pb-20">
        <div className="mx-auto grid max-w-7xl items-center gap-12 px-4 sm:px-6 lg:grid-cols-12 lg:px-8">
          <div className="space-y-6 lg:col-span-7">
            <div className="inline-flex items-center gap-2 rounded-full border border-sky-500/30 bg-sky-500/10 px-3.5 py-1.5 text-xs font-extrabold text-sky-600 dark:text-sky-300">
              <Sparkles className="h-3.5 w-3.5" />
              <span>B1 ve B2 Uçak Bakım Teknisyenleri İçin</span>
            </div>

            <h1 className="text-3xl font-black tracking-tight text-[var(--text-primary)] sm:text-5xl lg:text-[3.25rem] lg:leading-[1.12]">
              Uçak Bakım Kayıtlarınızı{' '}
              <span className="bg-gradient-to-r from-sky-500 to-emerald-400 bg-clip-text text-transparent">
                30 Saniyede
              </span>{' '}
              Tamamlayın.
            </h1>

            <p className="max-w-xl text-base leading-relaxed text-[var(--text-secondary)] sm:text-lg">
              Vardiya sonu Excel doldurma zahmetini geride bırakın. B1 ve B2 OJT
              kayıtlarınızı iş başında girin, eksik ATA bölümlerinizi anlık
              takip edin ve defterinizi tek dokunuşla resmi Excel formatında
              dışa aktarın.
            </p>

            <div className="flex flex-wrap items-center gap-3.5 pt-1">
              <button
                type="button"
                onClick={openDownloadModal}
                className="inline-flex items-center gap-2.5 rounded-2xl bg-sky-600 px-6 py-3.5 text-sm font-extrabold text-white shadow-xl shadow-sky-600/25 transition hover:bg-sky-500 sm:text-base"
              >
                <Download className="h-5 w-5" />
                <span>Uygulamayı İndir</span>
              </button>

              <a
                href="#moduller"
                className="inline-flex items-center gap-2 rounded-2xl border border-[var(--border-strong)] bg-[var(--bg-surface)] px-6 py-3.5 text-sm font-extrabold text-[var(--text-primary)] transition hover:border-sky-500/50 sm:text-base"
              >
                <span>Modülleri İncele</span>
                <ArrowRight className="h-4 w-4 text-sky-500" />
              </a>
            </div>

            <div className="flex flex-wrap items-center gap-5 pt-1 text-xs font-bold text-[var(--text-secondary)]">
              <span className="inline-flex items-center gap-1.5">
                <ShieldCheck className="h-4 w-4 text-emerald-500" />
                Tamamen Çevrimdışı Çalışır
              </span>
              <span className="inline-flex items-center gap-1.5">
                <CheckCircle2 className="h-4 w-4 text-sky-500" />
                Verileriniz Yalnızca Cihazınızda Kalır
              </span>
            </div>
          </div>

          <div className="lg:col-span-5">
            <HeroPhoneShowcase />
          </div>
        </div>
      </section>

      {/* 2. SAYILARLA STAMP */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-2 gap-4 rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 shadow-sm sm:grid-cols-4 sm:p-8">
          <div className="text-center">
            <div className="text-3xl font-black text-sky-500 sm:text-4xl">
              <AnimatedCounter target={46} />
            </div>
            <div className="mt-1 text-xs font-bold text-[var(--text-secondary)]">
              ATA Bölümü
            </div>
          </div>
          <div className="text-center">
            <div className="text-3xl font-black text-emerald-500 sm:text-4xl">
              <AnimatedCounter target={441} />
            </div>
            <div className="mt-1 text-xs font-bold text-[var(--text-secondary)]">
              B1 Katalog Görevi
            </div>
          </div>
          <div className="text-center">
            <div className="text-3xl font-black text-amber-500 sm:text-4xl">
              <AnimatedCounter target={30} prefix="<" suffix=" sn" />
            </div>
            <div className="mt-1 text-xs font-bold text-[var(--text-secondary)]">
              Ortalama Kayıt Süresi
            </div>
          </div>
          <div className="text-center">
            <div className="text-3xl font-black text-[var(--text-primary)] sm:text-4xl">
              <AnimatedCounter target={100} prefix="%" />
            </div>
            <div className="mt-1 text-xs font-bold text-[var(--text-secondary)]">
              Cihaz İçi Veri Gizliliği
            </div>
          </div>
        </div>
      </section>

      {/* 3. SADE DEĞER ÖNERİSİ (3 NET KART) */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="max-w-2xl">
          <span className="font-mono-tech text-xs font-bold uppercase tracking-wider text-sky-500">
            NEDEN STAMP?
          </span>
          <h2 className="mt-1 text-2xl font-black tracking-tight text-[var(--text-primary)] sm:text-3xl">
            Saha Temposuna Uygun, Yalın İş Akışı
          </h2>
        </div>

        <div className="mt-8 grid gap-6 md:grid-cols-3">
          {VALUE_CARDS.map((card) => {
            const Icon = card.icon;
            return (
              <div
                key={card.title}
                className="rounded-3xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-6"
              >
                <div className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-sky-500/15 text-sky-500">
                  <Icon className="h-5 w-5" />
                </div>
                <h3 className="mt-4 text-lg font-extrabold text-[var(--text-primary)]">
                  {card.title}
                </h3>
                <p className="mt-2 text-sm leading-relaxed text-[var(--text-secondary)]">
                  {card.desc}
                </p>
              </div>
            );
          })}
        </div>
      </section>

      {/* 4. ÜÇ TEMEL MODÜL */}
      <section
        id="moduller"
        className="mx-auto max-w-7xl scroll-mt-24 px-4 sm:px-6 lg:px-8"
      >
        <div className="text-center">
          <span className="font-mono-tech text-xs font-bold uppercase tracking-wider text-sky-500">
            MODÜLLER
          </span>
          <h2 className="mt-1 text-2xl font-black tracking-tight text-[var(--text-primary)] sm:text-3xl">
            Üç Temel Modül, Tek Düzenli Yapı
          </h2>
        </div>

        <div className="mt-8 grid gap-6 md:grid-cols-3">
          <Link
            href="/logbook"
            className="group flex flex-col justify-between rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 transition hover:-translate-y-0.5 hover:border-sky-500"
          >
            <div>
              <div className="inline-flex h-12 w-12 items-center justify-center rounded-2xl bg-sky-500/15 text-sky-500">
                <BookOpen className="h-6 w-6" />
              </div>
              <h3 className="mt-4 text-xl font-black text-[var(--text-primary)]">
                Logbook
              </h3>
              <p className="mt-2 text-sm leading-relaxed text-[var(--text-secondary)]">
                B1 ve B2 görev kataloğu takibi, başvuru öncesi Defter Denetçisi
                ve resmi OJT PDF/Excel çıktıları.
              </p>
            </div>
            <div className="mt-6 inline-flex items-center gap-1.5 text-sm font-extrabold text-sky-500">
              <span>Detayları İncele</span>
              <ArrowRight className="h-4 w-4 transition group-hover:translate-x-1" />
            </div>
          </Link>

          <Link
            href="/experience"
            className="group flex flex-col justify-between rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 transition hover:-translate-y-0.5 hover:border-emerald-500"
          >
            <div>
              <div className="inline-flex h-12 w-12 items-center justify-center rounded-2xl bg-emerald-500/15 text-emerald-500">
                <Briefcase className="h-6 w-6" />
              </div>
              <h3 className="mt-4 text-xl font-black text-[var(--text-primary)]">
                Experience
              </h3>
              <p className="mt-2 text-sm leading-relaxed text-[var(--text-secondary)]">
                Mevcut Excel dosyalarını içe aktarma, Tek Sayfalık Deneyim
                Karnesi ve fotoğraflı <code className="font-mono-tech">.zip</code>{' '}
                yedekleme.
              </p>
            </div>
            <div className="mt-6 inline-flex items-center gap-1.5 text-sm font-extrabold text-emerald-500">
              <span>Detayları İncele</span>
              <ArrowRight className="h-4 w-4 transition group-hover:translate-x-1" />
            </div>
          </Link>

          <Link
            href="/follow-up"
            className="group flex flex-col justify-between rounded-3xl border border-[var(--border-strong)] bg-[var(--bg-surface)] p-6 transition hover:-translate-y-0.5 hover:border-amber-500"
          >
            <div>
              <div className="inline-flex h-12 w-12 items-center justify-center rounded-2xl bg-amber-500/15 text-amber-500">
                <ClipboardList className="h-6 w-6" />
              </div>
              <h3 className="mt-4 text-xl font-black text-[var(--text-primary)]">
                Follow-Up
              </h3>
              <p className="mt-2 text-sm leading-relaxed text-[var(--text-secondary)]">
                Hızlı saha notları, tescil bazlı Uçak Hafızası (Tail Memory) ve
                ATA bölümüne göre arıza arşivi.
              </p>
            </div>
            <div className="mt-6 inline-flex items-center gap-1.5 text-sm font-extrabold text-amber-500">
              <span>Detayları İncele</span>
              <ArrowRight className="h-4 w-4 transition group-hover:translate-x-1" />
            </div>
          </Link>
        </div>
      </section>

      {/* 5. DEFTER DENETÇİSİ (PRE-AUDIT CHECK) */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <PreAuditShowcase />
      </section>

      {/* 6. TEK SAYFALIK DENEYİM KARNESİ */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <CareerScorecardShowcase />
      </section>

      {/* 7. AI İLE TASK CARD TARAMA */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <AiScanShowcase />
      </section>

      {/* 6. ALT CTA */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="flex flex-col items-start justify-between gap-6 rounded-3xl border border-sky-500/30 bg-[#0F172A] p-8 text-white sm:flex-row sm:items-center sm:p-10">
          <div className="space-y-2">
            <h2 className="text-2xl font-black sm:text-3xl">
              Bakım Defterinizi Cebinizde Taşıyın.
            </h2>
            <p className="max-w-xl text-sm leading-relaxed text-slate-300">
              Tüm temel modüller kalıcı olarak ücretsizdir. Yüksek kotalı yapay
              zeka tarama paketi için{' '}
              <Link
                href="/pro"
                className="inline-flex items-center gap-1 font-bold text-amber-300 hover:underline"
              >
                <Lock className="h-3 w-3" />
                STAMP Pro
              </Link>{' '}
              sayfasını inceleyebilirsiniz.
            </p>
          </div>

          <button
            type="button"
            onClick={openDownloadModal}
            className="shrink-0 inline-flex items-center gap-2 rounded-2xl bg-sky-500 px-6 py-3.5 text-sm font-extrabold text-slate-950 transition hover:bg-sky-400"
          >
            <Download className="h-4 w-4" />
            <span>Uygulamayı İndir</span>
          </button>
        </div>
      </section>
    </div>
  );
}
