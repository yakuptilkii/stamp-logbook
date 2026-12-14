# STAMP - Logbook Tracker | Web Sitesi ve Cloudflare Altyapısı (`website/`)

Uçak bakım teknisyenleri (B1 / B2) için geliştirilen **STAMP - Logbook Tracker** mobil uygulamasının tanıtım web sitesi, kilitli (**Yakında**) Pro abonelik altyapısı ve **Cloudflare Workers (`vinext` + `cf`)** dağıtım yapılandırması.

## Sayfa Haritası
- `/` — **Ana Sayfa**: Uygulama tanıtımı, rakamlarla özet, yalın değer önerileri, üç temel modül ve yapay zeka destekli görev kartı tarama vitrini.
- `/logbook` — **Logbook**: 46 ATA bölümü ve 441 B1 görev kataloğu, aktif/pasif kayıt yönetimi ve resmi OJT Excel çıktıları.
- `/experience` — **Experience**: İki adımlı akıllı Excel içe aktarma, kronolojik bakım arşivi ve fotoğraflı `.zip` yedekleme.
- `/follow-up` — **Follow-Up**: Notlar, Arızalar, Bölümler ve Ara sekmeleriyle saha notları ve arıza-çözüm arşivi.
- `/pro` — **STAMP Pro**: Abonelik planları (**Şu an kilitli / "Yakında"**; ödeme altyapısı hazır).

## Yerel Geliştirme ve Derleme Komutları
```powershell
cd c:\logbook\website

# Standart Next.js çalışma akışı
npm.cmd run dev          # Geliştirme sunucusu (http://localhost:3000)
npm.cmd run build        # Next.js üretim derlemesi
npm.cmd run start        # Next.js üretim sunucusu (http://localhost:3000)

# Cloudflare Workers (vinext + cf) çalışma akışı
npm.cmd run dev:vinext   # Cloudflare Vite ortamında geliştirme (http://localhost:3001)
npm.cmd run build:vinext # Cloudflare Workers üretim paketi ve statik önbellek derlemesi
npm.cmd run start:vinext # Derlenen Worker paketini yerelde önizleme
npm.cmd run deploy:vinext # Cloudflare Workers üzerine dağıtım
```

## Cloudflare Altyapısı (`cloudflare.config.ts` & `vite.config.ts`)
- **Worker Adı**: `stamp-website`
- **Çalışma Zamanı**: Cloudflare Workers + Workers Static Assets (`vinext` App Router adaptörü)
- **Özel Alan Adı (`stamplogbook.app`) Bağlama**:
  1. `stamplogbook.app` alan adını Cloudflare hesabınıza (`Zone`) ekleyin.
  2. `npx.cmd cf auth login` (veya CI ortamında `CLOUDFLARE_API_TOKEN`) ile oturum açın.
  3. `npm.cmd run deploy:vinext` komutuyla Worker dağıtımını tamamlayın ve Cloudflare panelinden `stamplogbook.app` özel alan adını `stamp-website` Worker servisine bağlayın.

## İleride STAMP Pro Web Satışını Aktifleştirme
1. `.env.example` dosyasını referans alarak ödeme sağlayıcı gizli anahtarlarını Cloudflare Worker Secrets üzerinden tanımlayın.
2. `src/lib/billing/providers.ts` içindeki seçili ödeme sağlayıcı adaptörünü (`stripe` veya `iyzico`) gerçek API çağrısıyla bağlayın.
3. `NEXT_PUBLIC_PRO_CHECKOUT_ENABLED=true` yaptığınız anda `/pro` sayfasındaki abonelik adımı ile `/api/checkout` ve `/api/webhooks/billing` uç noktaları devreye girer.
