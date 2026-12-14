import type { Metadata } from 'next';
import React from 'react';
import { FollowUpPageClient } from '@/components/pages/FollowUpPageClient';

export const metadata: Metadata = {
  title: 'Follow-Up — Saha Notları ve Yapılandırılmış Arıza Takibi',
  description:
    'Notlar, Arızalar, Bölümler ve Ara sekmeleriyle saha notlarınızı ve arıza çözümlerinizi ATA bölümleri altında düzenli tutun.',
};

export default function FollowUpPage() {
  return <FollowUpPageClient />;
}
