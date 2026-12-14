import type { Metadata } from 'next';
import React from 'react';
import { LogbookPageClient } from '@/components/pages/LogbookPageClient';

export const metadata: Metadata = {
  title: 'Logbook — B1 ve B2 Katalog Takibi, Resmi Excel Çıktısı',
  description:
    '46 ATA bölümü ve 441 görevlik B1 ve B2 OJT kataloğu, aktif/pasif kayıt yönetimi ve tek dokunuşla iki farklı resmi Excel çıktısı.',
};

export default function LogbookPage() {
  return <LogbookPageClient />;
}
