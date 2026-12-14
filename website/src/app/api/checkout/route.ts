import { NextResponse } from 'next/server';
import { isProCheckoutEnabled } from '@/lib/billing/config';
import { getPaymentProvider } from '@/lib/billing/providers';
import type { CheckoutSessionRequest } from '@/lib/billing/types';

export async function GET() {
  return NextResponse.json({
    enabled: isProCheckoutEnabled(),
    status: isProCheckoutEnabled() ? 'ready' : 'coming_soon',
    message: isProCheckoutEnabled()
        ? 'STAMP Pro web satışı aktif.'
        : 'STAMP Pro web abonelik satışı yakında hizmete açılacaktır.',
  });
}

export async function POST(request: Request) {
  // Sunucu katmanı güvenlik kilidi: şalter kapalıyken hiçbir ödeme oturumu başlatılamaz.
  if (!isProCheckoutEnabled()) {
    return NextResponse.json(
      {
        enabled: false,
        code: 'PRO_COMING_SOON',
        message:
          'STAMP Pro web üzerinden abonelik satışı henüz aktif değildir (Yakında).',
      },
      { status: 503 },
    );
  }

  let body: Partial<CheckoutSessionRequest>;
  try {
    body = (await request.json()) as Partial<CheckoutSessionRequest>;
  } catch {
    return NextResponse.json(
      { error: 'INVALID_JSON', message: 'Geçersiz istek gövdesi.' },
      { status: 400 },
    );
  }

  if (body.planId !== 'pro_monthly' && body.planId !== 'pro_yearly') {
    return NextResponse.json(
      { error: 'INVALID_PLAN', message: 'Geçerli bir Pro plan seçilmelidir.' },
      { status: 400 },
    );
  }

  const email = (body.customerEmail ?? '').trim();
  if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return NextResponse.json(
      { error: 'INVALID_EMAIL', message: 'Geçerli bir e-posta adresi girin.' },
      { status: 400 },
    );
  }

  const provider = getPaymentProvider();
  if (!provider.isConfigured()) {
    return NextResponse.json(
      {
        error: 'PROVIDER_NOT_CONFIGURED',
        message: 'Ödeme sağlayıcısı yapılandırması tamamlanmamış.',
      },
      { status: 503 },
    );
  }

  try {
    const session = await provider.createCheckoutSession({
      planId: body.planId,
      customerEmail: email,
      licenseCategory: body.licenseCategory,
      deviceBindingCode: body.deviceBindingCode,
    });
    return NextResponse.json({ enabled: true, session });
  } catch {
    return NextResponse.json(
      {
        error: 'CHECKOUT_FAILED',
        message: 'Ödeme oturumu başlatılamadı. Lütfen daha sonra tekrar deneyin.',
      },
      { status: 500 },
    );
  }
}
