import type { Metadata } from 'next';
import React from 'react';
import { LegalPageLayout } from '@/components/legal/LegalPageLayout';

export const metadata: Metadata = {
  title: 'KVKK Aydınlatma Metni',
  description:
      '6698 sayılı Kişisel Verilerin Korunması Kanunu (KVKK) kapsamında STAMP - Logbook Tracker aydınlatma metni.',
};

export default function KvkkPage() {
  return (
    <LegalPageLayout
      activePath="/kvkk"
      badge="6698 SAYILI KANUN · KVKK"
      title="KVKK Aydınlatma Metni"
      updatedAt="29 Kasım 2026"
      lead="İşbu Aydınlatma Metni, 6698 sayılı Kişisel Verilerin Korunması Kanunu (“KVKK”) uyarınca STAMP - Logbook Tracker mobil uygulaması ve stamplogbook.app web sitesi kullanıcılarını veri işleme süreçleri hakkında bilgilendirmek amacıyla hazırlanmıştır."
      sections={[
        {
          title: '1. Veri Sorumlusu ve İletişim',
          paragraphs: [
            'STAMP - Logbook Tracker platformu kapsamında veri sorumlusu sıfatıyla yürütülen süreçlere ilişkin taleplerinizi destek@stamplogbook.app e-posta adresi üzerinden yazılı olarak iletebilirsiniz.',
          ],
        },
        {
          title: '2. İşlenen Veri Kategorileri ve Saklama Yöntemi',
          paragraphs: [
            'STAMP yerel-öncelikli bir mobil uygulamadır. Uygulama içine girdiğiniz aşağıdaki veri kategorileri varsayılan olarak yalnızca kendi mobil cihazınızda işlenir ve saklanır:',
          ],
          bullets: [
            'Kimlik ve Lisans Bilgileri: Ad soyad, doğum tarihi, lisans numarası ve lisans kategorisi (yalnızca PDF/Excel defter kapağı ve Deneyim Karnesi üretimi için cihazınızda tutulur).',
            'Mesleki Deneyim Kayıtları: Bakım tarihi, istasyon kodu, uçak tipi, tescil, referans numarası, onaylayıcı adı ve saha notları.',
            'Görsel Kayıtlar: Cihaz hafızasında saklanan görev kartı ve teknik belge fotoğrafları.',
            'Teknik Kullanım Bilgileri: Yapay zeka tarama kotası kontrolü için kullanılan anonim uygulama kurulum tanımlayıcısı ve hata günlükleri.',
          ],
        },
        {
          title: '3. Kişisel Verilerin İşlenme Amaçları ve Hukuki Sebebi',
          paragraphs: [
            'Verileriniz; KVKK’nın 5. maddesinde belirtilen “bir sözleşmenin kurulması veya ifasıyla doğrudan doğruya ilgili olması” ve “açık rıza” hukuki sebeplerine dayanarak şu amaçlarla işlenmektedir:',
          ],
          bullets: [
            'Uçak bakım görevlerinin katalog bazında takip edilmesi ve başvuru öncesi Defter Denetçisi kontrollerinin cihaz içinde yürütülmesi,',
            'Resmi OJT PDF/Excel çıktılarının ve Tek Sayfalık Deneyim Karnesinin kullanıcı talebiyle oluşturulması,',
            'Açık rıza vermeniz halinde seçtiğiniz görev kartı fotoğrafının yapay zeka destekli metin okuma servisiyle ayrıştırılması.',
          ],
        },
        {
          title: '4. Kişisel Verilerin Aktarılması',
          paragraphs: [
            'Cihaz içi veritabanınızda yer alan kayıtlar tarafımızca erişilemez ve üçüncü kişilere aktarılmaz. Yalnızca açık rızanızla yapay zeka belge tarama özelliğini tetiklediğinizde ilgili belge görseli anlık metin çözümleme amacıyla bulut altyapısına iletilir; kalıcı olarak depolanmaz.',
          ],
        },
        {
          title: '5. İlgili Kişinin KVKK Madde 11 Kapsamındaki Hakları',
          paragraphs: [
            'KVKK’nın 11. maddesi uyarınca veri sahipleri;',
          ],
          bullets: [
            'Kişisel verilerinin işlenip işlenmediğini öğrenme ve işlenmişse bilgi talep etme,',
            'İşlenme amacını ve bunların amacına uygun kullanılıp kullanılmadığını öğrenme,',
            'Eksik veya yanlış işlenmiş olması halinde düzeltilmesini veya silinmesini isteme,',
            'Kanuna aykırı işleme nedeniyle zarara uğraması halinde zararın giderilmesini talep etme haklarına sahiptir.',
          ],
        },
      ]}
    />
  );
}
