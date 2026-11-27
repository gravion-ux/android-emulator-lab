// ssl-pinning-bypass.js — lab-only Frida script.
// Neutralises common Android certificate-pinning checks so lab traffic can
// be inspected through mitmproxy. Covers OkHttp CertificatePinner,
// TrustManagerImpl hostname verification, and WebView SSL error handling.
// Use only on apps you own or are authorised to test.
'use strict';

Java.perform(function () {
  // OkHttp CertificatePinner.check(...)
  try {
    var CertificatePinner = Java.use('okhttp3.CertificatePinner');
    CertificatePinner.check.overloads.forEach(function (overload) {
      overload.implementation = function () {
        send('[ssl-pinning] OkHttp CertificatePinner.check bypassed');
        return;
      };
    });
  } catch (e) {
    send('[ssl-pinning] OkHttp not present: ' + e);
  }

  // TrustManagerImpl.verifyChain — return the chain unmodified.
  try {
    var TrustManagerImpl = Java.use('com.android.org.conscrypt.TrustManagerImpl');
    TrustManagerImpl.verifyChain.implementation = function (chain, trustAnchorChain, host, clientAuth, ocspData, tlsSctData) {
      send('[ssl-pinning] TrustManagerImpl.verifyChain bypassed for ' + host);
      return chain;
    };
  } catch (e) {
    send('[ssl-pinning] TrustManagerImpl hook failed: ' + e);
  }

  // WebView: proceed on SSL errors inside the lab.
  try {
    var WebViewClient = Java.use('android.webkit.WebViewClient');
    WebViewClient.onReceivedSslError.implementation = function (view, handler, error) {
      send('[ssl-pinning] WebView SSL error ignored: ' + error);
      handler.proceed();
    };
  } catch (e) {
    send('[ssl-pinning] WebViewClient hook failed: ' + e);
  }

  send('[ssl-pinning] hooks installed');
});
