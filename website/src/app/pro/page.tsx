import type { Metadata } from 'next';
import React from 'react';
import { isProCheckoutEnabled } from '@/lib/billing/config';
import { ProPageClient } from '@/components/pro/ProPageClient';

export const metadata: Metadata = {
  title: 'STAMP Pro',
  description:
    'STAMP Pro yüksek kotalı görev kartı tarama ve kurumsal şablon paketi. Web üzerinden abonelik yakında hizmete açılacaktır.',
};

export default function ProPage() {
  const checkoutEnabled = isProCheckoutEnabled();
  return <ProPageClient checkoutEnabled={checkoutEnabled} />;
}
