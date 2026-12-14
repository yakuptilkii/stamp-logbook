import type { Metadata } from 'next';
import React from 'react';
import { LegalPageLayout } from '@/components/legal/LegalPageLayout';

export const metadata: Metadata = {
  title: 'Kullanım Koşulları',
  description:
      'STAMP - Logbook Tracker mobil uygulaması ve web sitesi kullanım koşulları ve sorumluluk sınırları.',
};

export default function TermsOfUsePage() {
  return (
    <LegalPageLayout
      activePath="/kullanim-kosullari"
      badge="KULLANIM KOŞULLARI"
      title="Kullanım Koşulları"
      updatedAt="29 Kasım 2026"
      lead="STAMP - Logbook Tracker uygulamasını ve stamplogbook.app web sitesini kullanarak aşağıdaki kullanım koşullarını kabul etmiş sayılırsınız."
      sections={[
        {
          title: '1. Hizmetin Kapsamı ve Amacı',
          paragraphs: [
            'STAMP - Logbook Tracker; uçak bakım teknisyenlerinin (B1 / B2) tamamladıkları bakım görevlerini, deneyim arşivlerini ve teknik saha notlarını düzenli biçimde kaydetmelerine yardımcı olan kişisel bir dijital kayıt ve hazırlık aracıdır.',
          ],
        },
        {
          title: '2. Resmi OJT / SHGM / EASA Süreçleri ve Kullanıcı Sorumluluğu',
          paragraphs: [
            'Uygulama tarafından üretilen PDF/Excel defter çıktıları, Defter Denetçisi (Pre-Audit Check) uyarıları ve Tek Sayfalık Deneyim Karnesi yalnızca hazırlık ve düzenleme kolaylığı sağlar; herhangi bir sivil havacılık otoritesinin (SHGM, EASA vb.) veya bakım kuruluşunun resmi onayı yerine geçmez.',
          ],
          bullets: [
            'Girilen tarih, istasyon, uçak tescili, iş emri referansı ve bakım açıklamalarının doğruluğundan tamamen kullanıcı sorumludur.',
            'Resmi başvuru dosyalarında aranan ıslak imza, yetkili onaylayıcı kaşesi ve kalite birimi kontrollerinin tamamlanması kullanıcının yükümlülüğündedir.',
          ],
        },
        {
          title: '3. Teknik Notlar (Follow-Up) ve Bakım Emniyeti',
          paragraphs: [
            'Follow-Up ve Uçak Hafızası (Tail Memory) modüllerinde tutulan arıza notları yalnızca kişisel referans niteliğindedir. Hava aracı üzerindeki her türlü bakım işlemi mutlaka güncel onaylı teknik dokümanlara (AMM, TSM, IPC, SB, MEL vb.) ve çalıştığınız bakım kuruluşunun prosedürlerine uygun olarak icra edilmelidir.',
          ],
        },
        {
          title: '4. Kurumsal Gizlilik ve Tescil Maskeleme',
          paragraphs: [
            'Çalıştığınız bakım kuruluşunun bilgi güvenliği politikalarına uymak kullanıcının sorumluluğundadır. Dışa aktarım sırasında sunulan tescil gizleme seçenekleri ve Deneyim Karnesindeki referans maskeleme özellikleri bu uyumu kolaylaştırmak için tasarlanmıştır.',
          ],
        },
        {
          title: '5. Yedekleme Sorumluluğu',
          paragraphs: [
            'Veriler gizlilik gereği yalnızca kullanıcının kendi cihazında saklandığından, cihaz kaybı, arızası veya sıfırlanması durumlarına karşı Ayarlar ekranındaki .zip yedekleme özelliğiyle düzenli yedek alınması önerilir.',
          ],
        },
      ]}
    />
  );
}
