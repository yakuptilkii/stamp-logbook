import type { BillingProviderName, SubscriptionPlan } from './types';

/**
 * STAMP Pro web satış şalteri.
 * Varsayılan olarak KAPALIDIR (`false`). Ödeme sağlayıcısı entegre edilip test
 * edildikten sonra `NEXT_PUBLIC_PRO_CHECKOUT_ENABLED=true` yapılarak açılır.
 */
export function isProCheckoutEnabled(): boolean {
  return process.env.NEXT_PUBLIC_PRO_CHECKOUT_ENABLED === 'true';
}

export function getConfiguredBillingProviderName(): BillingProviderName {
  const raw = (process.env.BILLING_PROVIDER ?? 'unconfigured')
    .trim()
    .toLowerCase();
  if (
    raw === 'stripe' ||
    raw === 'iyzico' ||
    raw === 'paddle' ||
    raw === 'lemonsqueezy'
  ) {
    return raw;
  }
  return 'unconfigured';
}

export const STAMP_PLANS: readonly SubscriptionPlan[] = [
  {
    id: 'free',
    name: 'STAMP Standart',
    badge: 'Aktif ve Ücretsiz',
    description:
      'B1 ve B2 uçak bakım teknisyenleri için çevrimdışı OJT defteri, deneyim arşivi ve arıza takip altyapısı.',
    priceDisplay: '₺0',
    periodDisplay: 'kalıcı ücretsiz',
    interval: 'forever',
    aiDailyScanLimit: 10,
    isPro: false,
    features: [
      { label: '46 ATA bölümü ve 441 B1 katalog görevi takibi', included: true },
      { label: 'Sınırsız Experience kaydı ve Follow-Up arıza notu', included: true },
      { label: 'Akıllı Excel içe aktarma ve iki tip resmi Excel çıktısı', included: true },
      { label: 'Günde 10 adet yapay zeka destekli görev kartı tarama', included: true },
      { label: 'Tamamen çevrimdışı yerel depolama ve fotoğraflı .zip yedekleme', included: true },
      { label: 'Günde 100 adet yüksek kotalı görev kartı tarama', included: false },
      { label: 'Ek kurumsal PDF ve Excel kapak şablonları', included: false },
      { label: 'Web hesabı ile cihazlar arası Pro lisans eşitleme', included: false },
    ],
  },
  {
    id: 'pro_monthly',
    name: 'STAMP Pro (Aylık)',
    badge: 'Yakında',
    description:
      'Yoğun hat ve üs bakım vardiyalarında yüksek tarama kotası ve gelişmiş raporlama isteyen teknisyenler için.',
    priceDisplay: 'Yakında',
    periodDisplay: 'aylık abonelik',
    interval: 'month',
    aiDailyScanLimit: 100,
    isPro: true,
    features: [
      { label: 'STAMP Standart planındaki tüm çevrimdışı modüller', included: true },
      {
        label: 'Günde 100 adet yapay zeka destekli görev kartı tarama',
        included: true,
        highlight: true,
      },
      {
        label: 'Gelişmiş PDF ve resmi OJT şablon özelleştirme seçenekleri',
        included: true,
        highlight: true,
      },
      {
        label: 'Web üzerinden fatura, abonelik ve cihaz lisans yönetimi',
        included: true,
      },
      { label: 'Yeni modüllere ve katalog güncellemelerine erken erişim', included: true },
    ],
  },
  {
    id: 'pro_yearly',
    name: 'STAMP Pro (Yıllık)',
    badge: 'Yakında · Avantajlı',
    description:
      'Tüm OJT ve lisans hazırlık dönemini tek paketle tamamlamak isteyen teknisyenler için yıllık abonelik planı.',
    priceDisplay: 'Yakında',
    periodDisplay: 'yıllık abonelik',
    interval: 'year',
    aiDailyScanLimit: 100,
    isPro: true,
    features: [
      { label: 'STAMP Pro (Aylık) planındaki tüm özellikler', included: true },
      {
        label: 'Günde 100 adet yapay zeka destekli görev kartı tarama',
        included: true,
        highlight: true,
      },
      {
        label: 'Yıllık abonelikte 2 ay fiyat avantajı',
        included: true,
        highlight: true,
      },
      { label: 'Öncelikli teknik destek ve katalog güncelleme talebi', included: true },
    ],
  },
] as const;
