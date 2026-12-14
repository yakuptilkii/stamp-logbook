import { NextResponse } from 'next/server';
import { isProCheckoutEnabled } from '@/lib/billing/config';
import { getPaymentProvider } from '@/lib/billing/providers';

export async function POST(request: Request) {
  if (!isProCheckoutEnabled()) {
    return NextResponse.json(
      {
        enabled: false,
        code: 'PRO_COMING_SOON',
        message: 'Faturalama webhook uç noktası ödeme fazına kadar kapalıdır.',
      },
      { status: 503 },
    );
  }

  const rawBody = await request.text();
  const provider = getPaymentProvider();
  const verification = await provider.verifyAndParseWebhook(
    rawBody,
    request.headers,
  );

  if (!verification.verified) {
    return NextResponse.json(
      { error: 'INVALID_SIGNATURE', message: 'Webhook imzası doğrulanamadı.' },
      { status: 401 },
    );
  }

  // Ödeme fazında burada Firebase (slot-ddea5) üzerindeki kullanıcı/cihaz Pro yetkisi
  // (`ai_pro_daily_limit = 100`) güncellenecektir.
  return NextResponse.json({
    received: true,
    eventType: verification.eventType,
  });
}
