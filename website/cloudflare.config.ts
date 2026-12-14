import { bindings, defineConfig, defineWorker } from "cf/config";

export default defineConfig({
  worker: defineWorker({
    name: "stamp-website",
    entrypoint: "vinext/server/fetch-handler",
    compatibilityDate: "2026-11-28",
    observability: {
      enabled: true,
    },
    assets: {
      htmlHandling: "none",
      notFoundHandling: "none",
      runWorkerFirst: ["/*", "!/_next/static/*", "!/*/_next/static/*"],
    },
    env: {
      ASSETS: bindings.assets(),
      NEXT_PUBLIC_SITE_URL: bindings.text("https://stamplogbook.app"),
      NEXT_PUBLIC_PRO_CHECKOUT_ENABLED: bindings.text("false"),
      BILLING_PROVIDER: bindings.text("unconfigured"),
      FIREBASE_PROJECT_ID: bindings.text("slot-ddea5"),
    },
  }),
});
