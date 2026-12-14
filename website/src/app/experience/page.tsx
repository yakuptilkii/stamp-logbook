import type { Metadata } from 'next';
import React from 'react';
import { ExperiencePageClient } from '@/components/pages/ExperiencePageClient';

export const metadata: Metadata = {
  title: 'Experience — Akıllı Excel İçe Aktarma ve Bakım Arşivi',
  description:
    'Önceki yıllara ait Excel kayıtlarınızı kolayca uygulamaya aktarın, katalog dışı ek görevlerinizi kaydedin ve fotoğraflarla birlikte .zip yedeği alın.',
};

export default function ExperiencePage() {
  return <ExperiencePageClient />;
}
