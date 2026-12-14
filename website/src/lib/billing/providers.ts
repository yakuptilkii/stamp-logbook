import { getConfiguredBillingProviderName } from './config';
import type {
  CheckoutSessionRequest,
  CheckoutSessionResponse,
  PaymentProviderAdapter,
  WebhookVerificationResult,
} from './types';

class UnconfiguredPaymentAdapter implements PaymentProviderAdapter {
  readonly name = 'unconfigured' as const;

  isConfigured(): boolean {
    return false;
  }

  async createCheckoutSession(
    _req: CheckoutSessionRequest,
  ): Promise<CheckoutSessionResponse> {
    throw new Error(
      'BILLING_NOT_CONFIGURED: Ödeme sağlayıcısı henüz yapılandırılmadı.',
    );
  }

  async verifyAndParseWebhook(
    _rawBody: string,
    _headers: Headers,
  ): Promise<WebhookVerificationResult> {
    return { verified: false, eventType: 'ignored' };
  }
}

/**
 * Stripe adaptör iskeleti — ödeme altyapısı aktifleştirildiğinde `stripe` SDK veya
 * REST çağrısı doğrudan bu sınıfa bağlanır.
 */
class StripePaymentAdapterSkeleton implements PaymentProviderAdapter {
  readonly name = 'stripe' as const;

  isConfigured(): boolean {
    return Boolean(
      process.env.STRIPE_SECRET_KEY &&
        process.env.STRIPE_WEBHOOK_SECRET &&
        process.env.STRIPE_PRICE_PRO_MONTHLY &&
        process.env.STRIPE_PRICE_PRO_YEARLY,
    );
  }

  async createCheckoutSession(
    req: CheckoutSessionRequest,
  ): Promise<CheckoutSessionResponse> {
    if (!this.isConfigured()) {
      throw new Error('STRIPE_ENV_MISSING: Stripe ortam değişkenleri eksik.');
    }
    throw new Error(
      `STRIPE_IMPLEMENTATION_PENDING: Plan (${req.planId}) için Stripe Checkout oturumu ödeme fazında açılacaktır.`,
    );
  }

  async verifyAndParseWebhook(
    _rawBody: string,
    headers: Headers,
  ): Promise<WebhookVerificationResult> {
    const signature = headers.get('stripe-signature');
    if (!signature || !this.isConfigured()) {
      return { verified: false, eventType: 'ignored' };
    }
    return { verified: false, eventType: 'ignored' };
  }
}

/**
 * iyzico adaptör iskeleti — Türkiye yerel kart/taksitli satış senaryosu için hazır kontrat.
 */
class IyzicoPaymentAdapterSkeleton implements PaymentProviderAdapter {
  readonly name = 'iyzico' as const;

  isConfigured(): boolean {
    return Boolean(
      process.env.IYZICO_API_KEY && process.env.IYZICO_SECRET_KEY,
    );
  }

  async createCheckoutSession(
    req: CheckoutSessionRequest,
  ): Promise<CheckoutSessionResponse> {
    if (!this.isConfigured()) {
      throw new Error('IYZICO_ENV_MISSING: iyzico ortam değişkenleri eksik.');
    }
    throw new Error(
      `IYZICO_IMPLEMENTATION_PENDING: Plan (${req.planId}) için iyzico Checkout Form ödeme fazında açılacaktır.`,
    );
  }

  async verifyAndParseWebhook(
    _rawBody: string,
    headers: Headers,
  ): Promise<WebhookVerificationResult> {
    const signature = headers.get('x-iyz-signature-v3');
    if (!signature || !this.isConfigured()) {
      return { verified: false, eventType: 'ignored' };
    }
    return { verified: false, eventType: 'ignored' };
  }
}

export function getPaymentProvider(): PaymentProviderAdapter {
  const providerName = getConfiguredBillingProviderName();
  switch (providerName) {
    case 'stripe':
      return new StripePaymentAdapterSkeleton();
    case 'iyzico':
      return new IyzicoPaymentAdapterSkeleton();
    default:
      return new UnconfiguredPaymentAdapter();
  }
}
