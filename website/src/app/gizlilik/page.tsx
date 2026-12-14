import type { Metadata } from 'next';
import React from 'react';
import { LegalPageLayout } from '@/components/legal/LegalPageLayout';

export const metadata: Metadata = {
  title: 'Gizlilik Politikası',
  description:
      'STAMP - Logbook Tracker gizlilik politikası: yerel SQLite veri saklama, cihaz içi fotoğraf güvenliği ve yapay zeka belge tarama esasları.',
};

export default function PrivacyPolicyPage() {
  return (
    <LegalPageLayout
      activePath="/gizlilik"
      badge="GİZLİLİK POLİTİKASI"
      title="Gizlilik Politikası"
      updatedAt="29 Kasım 2026"
      lead="STAMP - Logbook Tracker, uçak bakım teknisyenlerinin bakım deneyimlerini ve saha notlarını en yüksek gizlilik standardıyla tutabilmesi için yerel-öncelikli (offline-first) mimariyle geliştirilmiştir."
      sections={[
        {
          title: '1. Cihaz İçi (Yerel) Veri Saklama Esası',
          paragraphs: [
            'Uygulama içerisine girdiğiniz tüm Logbook görev kayıtları, Experience deneyim geçmişi, Follow-Up arıza/çözüm notları, onaylayıcı isimleri ve profil/eğitim kapak bilgileriniz yalnızca kendi telefonunuzdaki yerel SQLite veritabanında saklanır.',
            'STAMP, bakım kayıtlarınızı merkezi bir bulut veritabanına otomatik olarak yüklemez ve kullanıcı hesabı açmayı zorunlu tutmaz.',
          ],
        },
        {
          title: '2. Görev Kartı Fotoğrafları ve Medya Güvenliği',
          paragraphs: [
            'Kayıtlarınıza eklediğiniz görev kartı (task card) ve teknik belge fotoğrafları, cihazınızın uygulamaya özel korumalı depolama alanında tutulur.',
          ],
          bullets: [
            'Fotoğraflarınız izniniz olmadan hiçbir sunucuya gönderilmez ve üçüncü taraflarla paylaşılmaz.',
            'Yedekleme (.zip) veya dışa aktarma (PDF / Excel / Deneyim Karnesi) işlemleri yalnızca sizin açık talebinizle cihazınızda oluşturulur ve seçtiğiniz paylaşım kanalıyla aktarılır.',
          ],
        },
        {
          title: '3. Yapay Zeka Destekli Belge Tarama İzni',
          paragraphs: [
            'İsteğe bağlı olarak sunduğumuz yapay zeka destekli görev kartı tarama özelliğini kullandığınızda, yalnızca o an seçtiğiniz veya çektiğiniz belge görseli metin alanlarının ayrıştırılması amacıyla şifreli bağlantı üzerinden geçici olarak işlenir.',
          ],
          bullets: [
            'Açık onayınız olmadan hiçbir görsel yapay zeka servisine iletilmez; bu izni Ayarlar veya ilk kurulum ekranından dilediğiniz an kapatabilirsiniz.',
            'İzin kapalıyken belge okuma işlemleri tamamen cihaz içi (offline OCR) motoruyla gerçekleştirilir.',
          ],
        },
        {
          title: '4. Hata Raporlama ve Üçüncü Taraf Paylaşımı',
          paragraphs: [
            'Uygulama kararlılığını artırmak amacıyla kullanılan anonim çökme kayıtları (Crashlytics), bakım içeriklerinizi, fotoğraflarınızı veya kişisel kimlik verilerinizi içermez.',
            'Verileriniz reklam ağlarına, veri simsarlarına veya yetkisiz üçüncü taraflara kesinlikle satılmaz ve aktarılmaz.',
          ],
        },
        {
          title: '5. Verilerin Silinmesi ve Kullanıcı Kontrolü',
          paragraphs: [
            'Tüm kayıtlarınız kendi cihazınızda tutulduğu için uygulama içinden kayıtlarınızı sildiğinizde veya uygulamayı cihazınızdan kaldırdığınızda yerel veritabanı ve uygulama içi fotoğraflar kalıcı olarak silinir.',
          ],
        },
      ]}
    />
  );
}
