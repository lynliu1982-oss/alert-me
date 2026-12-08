import { Capacitor, registerPlugin } from "@capacitor/core";

// StoreKit bridge for the Remind Me subscription (products "remindme_annual" and "remindme_weekly").
// The native plugin is ShijiSubscriptionPlugin (iOS, StoreKit 2). On the web there
// is no StoreKit, so every call resolves to "not subscribed / unavailable" and the
// app falls back to the local subscribed flag (localStorage "alterme-subscribed").
const subscriptionPlugin = Capacitor.getPlatform() === "ios" && Capacitor.isPluginAvailable("ShijiSubscription")
  ? registerPlugin("ShijiSubscription")
  : null;

function nativeSubscription() {
  return subscriptionPlugin || window.Capacitor?.Plugins?.ShijiSubscription || null;
}

if (Capacitor.isNativePlatform()) {
  window.shijiSubscription = {
    products() {
      const bridge = nativeSubscription();
      return bridge?.products ? bridge.products() : Promise.resolve({ products: [] });
    },
    purchase(productId) {
      const bridge = nativeSubscription();
      return bridge?.purchase ? bridge.purchase({ productId }) : Promise.resolve({ purchased: false, error: "unavailable" });
    },
    restore() {
      const bridge = nativeSubscription();
      return bridge?.restore ? bridge.restore() : Promise.resolve({ subscribed: false });
    },
    entitlement() {
      const bridge = nativeSubscription();
      return bridge?.entitlement ? bridge.entitlement() : Promise.resolve({ subscribed: false });
    },
  };
}
