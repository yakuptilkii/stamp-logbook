export type PlanId = 'free' | 'pro_monthly' | 'pro_yearly';
export type BillingInterval = 'forever' | 'month' | 'year';
export type BillingProviderName =
  | 'unconfigured'
  | 'stripe'
  | 'iyzico'
  | 'paddle'
  | 'lemonsqueezy';

export interface PlanFeature {
  label: string;
  included: boolean;
  highlight?: boolean;
}

export interface SubscriptionPlan {
  id: PlanId;
  name: string;
  badge?: string;
  description: string;
  priceDisplay: string;
  periodDisplay: string;
  interval: BillingInterval;
  aiDailyScanLimit: number;
  isPro: boolean;
  features: PlanFeature[];
}

export interface CheckoutSessionRequest {
  planId: Exclude<PlanId, 'free'>;
  customerEmail: string;
  licenseCategory?: 'B1' | 'B2';
  deviceBindingCode?: string;
}

export interface CheckoutSessionResponse {
  sessionId: string;
  checkoutUrl: string;
  provider: BillingProviderName;
  expiresAtIso: string;
}

export interface WebhookVerificationResult {
  verified: boolean;
  eventType:
    | 'subscription.activated'
    | 'subscription.renewed'
    | 'subscription.canceled'
    | 'payment.failed'
    | 'ignored';
  customerEmail?: string;
  planId?: PlanId;
  externalSubscriptionId?: string;
}

export interface PaymentProviderAdapter {
  readonly name: BillingProviderName;
  isConfigured(): boolean;
  createCheckoutSession(
    req: CheckoutSessionRequest,
  ): Promise<CheckoutSessionResponse>;
  verifyAndParseWebhook(
    rawBody: string,
    headers: Headers,
  ): Promise<WebhookVerificationResult>;
}
