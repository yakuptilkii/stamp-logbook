'use client';

import React, { useState } from 'react';
import Link from 'next/link';
import {
  CheckCircle2,
  Clock,
  CreditCard,
  Lock,
  ShieldCheck,
  Sparkles,
  XCircle,
} from 'lucide-react';
import { STAMP_PLANS } from '@/lib/billing/config';
import type { PlanId } from '@/lib/billing/types';
import { useAppUI } from '@/components/layout/ThemeProvider';

export function ProPageClient({ checkoutEnabled }: { checkoutEnabled: boolean }) {
  const { openDownloadModal } = useAppUI();
  const [selectedPlan, setSelectedPlan] =
    useState<Exclude<PlanId, 'free'>>('pro_yearly');
  const [email, setEmail] = useState('');
  const [statusMsg, setStatusMsg] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  const handleCheckoutAttempt = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!checkoutEnabled) {
      setStatusMsg(
        'STAMP Pro web satışı henüz açılmamıştır (Yakında). Ödeme altyapısı devreye alındığında aktifleşecektir.',
      );
      return;
    }

    setSubmitting(true);
    setStatusMsg(null);
    try {
      const res = await fetch('/api/checkout', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ planId: selectedPlan, customerEmail: email }),
      });
      const data = (await res.json()) as {
        message?: string;
        session?: { checkoutUrl?: string };
      };
      if (res.ok && data.session?.checkoutUrl) {
        window.location.href = data.session.checkoutUrl;
      } else {
        setStatusMsg(
          data.message ?? 'Ödeme altyapısı şu anda hazırlık aşamasındadır.',
        );
      }
    } catch {
      setStatusMsg('Bağlantı hatası oluştu.');
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="mx-auto max-w-7xl space-y-14 px-4 py-12 sm:px-6 sm:py-16 lg:px-8">
      {/* Üst Başlık ve Kilit ("Yakında") Bandı */}
      <div className="mx-auto max-w-3xl text-center">
        <div className="inline-flex items-center gap-2 rounded-full border border-amber-500/40 bg-amber-500/15 px-4 py-1.5 font-mono-tech text-xs font-extrabold uppercase tracking-wider text-amber-600 dark:text-amber-400">
          <Lock className="h-3.5 w-3.5" />
          <span>{checkoutEnabled ? 'STAMP PRO AKTİF' : 'YAKINDA · SATIŞ KAPALI'}</span>
        </div>

        <h1 className="mt-4 text-3xl font-black tracking-tight text-[var(--text-primary)] sm:text-5xl">
          STAMP Pro Aboneliği
        </h1>

        <p className="mt-4 text-base leading-relaxed text-[var(--text-secondary)]">
          STAMP içindeki çevrimdışı Logbook, Experience, Follow-Up modülleri ve
          günlük 10 adet görev kartı tarama hakkı{' '}
          <strong>kalıcı olarak ücretsizdir</strong>. Yoğun bakım temposunda
          günlük 100 tarama kotası ve gelişmiş rapor şablonları sunacak olan{' '}
          <strong>STAMP Pro web satışı yakında</strong> açılacaktır.
        </p>
      </div>

      {/* Kilitli Uyarı Kutusu (checkoutEnabled === false iken her zaman gösterilir) */}
      {!checkoutEnabled && (
        <div className="mx-auto max-w-4xl rounded-3xl border-2 border-amber-500/40 bg-amber-500/10 p-6 sm:p-8">
          <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
            <div className="flex items-start gap-3.5">
              <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-2xl bg-amber-500 text-slate-950">
                <Clock className="h-6 w-6" />
              </div>
              <div>
                <h2 className="text-lg font-black text-[var(--text-primary)]">
                  Web Üzerinden Abonelik Yakında Hizmete Açılacak
                </h2>
                <p className="mt-1 text-sm leading-relaxed text-[var(--text-secondary)]">
                  Ödeme altyapısı hazırlık aşamasında olduğu için satın alma
                  işlemleri şu anda kapalıdır. Bu süreçte STAMP mobil
                  uygulamasını ücretsiz indirerek tüm temel modülleri sınırsız
                  kullanabilirsiniz.
                </p>
              </div>
            </div>

            <button
              type="button"
              onClick={openDownloadModal}
              className="shrink-0 rounded-xl bg-sky-600 px-5 py-3 text-xs font-extrabold text-white shadow transition hover:bg-sky-500"
            >
              Ücretsiz Sürümü İndir
            </button>
          </div>
        </div>
      )}

      {/* Plan Kartları */}
      <div className="grid gap-6 lg:grid-cols-3">
        {STAMP_PLANS.map((plan) => {
          const isLockedPro = plan.isPro && !checkoutEnabled;
          return (
            <div
              key={plan.id}
              className={`relative flex flex-col justify-between rounded-3xl border p-6 shadow-lg sm:p-8 ${
                plan.id === 'pro_yearly'
                  ? 'border-amber-500/50 bg-[var(--bg-surface)]'
                  : 'border-[var(--border-strong)] bg-[var(--bg-surface)]'
              }`}
            >
              <div>
                <div className="flex items-center justify-between gap-2">
                  <h3 className="text-lg font-black text-[var(--text-primary)]">
                    {plan.name}
                  </h3>
                  {plan.badge && (
                    <span
                      className={`rounded-full px-2.5 py-0.5 font-mono-tech text-[10px] font-extrabold ${
                        plan.isPro
                          ? 'bg-amber-500/15 text-amber-600 dark:text-amber-400'
                          : 'bg-emerald-500/15 text-emerald-600 dark:text-emerald-400'
                      }`}
                    >
                      {plan.badge}
                    </span>
                  )}
                </div>

                <p className="mt-2 text-xs leading-relaxed text-[var(--text-secondary)]">
                  {plan.description}
                </p>

                <div className="mt-5 flex items-baseline gap-2 border-y border-[var(--border-subtle)] py-4">
                  <span className="font-mono-tech text-3xl font-black text-[var(--text-primary)]">
                    {plan.priceDisplay}
                  </span>
                  <span className="text-xs font-semibold text-[var(--text-muted)]">
                    / {plan.periodDisplay}
                  </span>
                </div>

                <ul className="mt-5 space-y-2.5 text-xs">
                  {plan.features.map((feat) => (
                    <li key={feat.label} className="flex items-start gap-2">
                      {feat.included ? (
                        <CheckCircle2
                          className={`mt-0.5 h-4 w-4 shrink-0 ${
                            feat.highlight
                              ? 'text-amber-500'
                              : 'text-emerald-500'
                          }`}
                        />
                      ) : (
                        <XCircle className="mt-0.5 h-4 w-4 shrink-0 text-[var(--text-muted)] opacity-50" />
                      )}
                      <span
                        className={
                          feat.included
                            ? feat.highlight
                              ? 'font-extrabold text-[var(--text-primary)]'
                              : 'font-medium text-[var(--text-secondary)]'
                            : 'text-[var(--text-muted)] line-through opacity-70'
                        }
                      >
                        {feat.label}
                      </span>
                    </li>
                  ))}
                </ul>
              </div>

              <div className="mt-8">
                {!plan.isPro ? (
                  <button
                    type="button"
                    onClick={openDownloadModal}
                    className="w-full rounded-xl bg-emerald-600 px-4 py-3 text-xs font-extrabold text-white transition hover:bg-emerald-500"
                  >
                    Uygulamayı Ücretsiz İndir
                  </button>
                ) : isLockedPro ? (
                  <button
                    type="button"
                    disabled
                    className="flex w-full cursor-not-allowed items-center justify-center gap-2 rounded-xl border border-amber-500/35 bg-amber-500/10 px-4 py-3 text-xs font-extrabold text-amber-600 opacity-80 dark:text-amber-400"
                  >
                    <Lock className="h-3.5 w-3.5" />
                    <span>Yakında Açılacak (Satış Kapalı)</span>
                  </button>
                ) : (
                  <button
                    type="button"
                    onClick={() =>
                      setSelectedPlan(plan.id as Exclude<PlanId, 'free'>)
                    }
                    className="flex w-full items-center justify-center gap-2 rounded-xl bg-sky-600 px-4 py-3 text-xs font-extrabold text-white transition hover:bg-sky-500"
                  >
                    <CreditCard className="h-3.5 w-3.5" />
                    <span>Bu Planı Seç</span>
                  </button>
                )}
              </div>
            </div>
          );
        })}
      </div>

      {/* Yalnızca NEXT_PUBLIC_PRO_CHECKOUT_ENABLED=true olduğunda aktifleşen hazır ödeme formu */}
      {checkoutEnabled && (
        <form
          onSubmit={handleCheckoutAttempt}
          className="mx-auto max-w-xl space-y-4 rounded-3xl border border-sky-500/40 bg-[var(--bg-surface)] p-6 shadow-xl"
        >
          <div className="flex items-center gap-2 text-sm font-extrabold text-[var(--text-primary)]">
            <Sparkles className="h-4 w-4 text-sky-500" />
            <span>Güvenli Abonelik Başlatma ({selectedPlan})</span>
          </div>
          <input
            type="email"
            required
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            placeholder="E-posta adresiniz"
            className="w-full rounded-xl border border-[var(--border-strong)] bg-[var(--bg-main)] px-4 py-3 text-sm text-[var(--text-primary)]"
          />
          <button
            type="submit"
            disabled={submitting}
            className="w-full rounded-xl bg-sky-600 px-5 py-3.5 text-sm font-extrabold text-white"
          >
            {submitting ? 'Yönlendiriliyor...' : 'Ödeme Adımına Geç'}
          </button>
          {statusMsg && (
            <p className="text-xs font-semibold text-amber-500">{statusMsg}</p>
          )}
        </form>
      )}

      {/* Güvenlik & Altyapı Notu */}
      <div className="mx-auto flex max-w-3xl flex-col items-center justify-between gap-4 rounded-2xl border border-[var(--border-subtle)] bg-[var(--bg-surface)] p-5 text-xs text-[var(--text-secondary)] sm:flex-row">
        <div className="flex items-center gap-2.5">
          <ShieldCheck className="h-5 w-5 shrink-0 text-emerald-500" />
          <span>
            Web aboneliği devreye alındığında kart bilgileriniz STAMP
            sunucularında tutulmaz; PCI-DSS uyumlu ödeme kuruluşu üzerinden
            işlenir.
          </span>
        </div>
        <Link
          href="/"
          className="shrink-0 font-extrabold text-sky-500 hover:underline"
        >
          ← Ana Sayfaya Dön
        </Link>
      </div>
    </div>
  );
}
