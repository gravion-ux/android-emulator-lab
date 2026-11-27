// crypto-hooks.js — lab-only Frida script.
// Logs JCA crypto operations (Cipher, MessageDigest, Mac) with algorithm,
// mode, and input/output sizes so encrypted lab traffic can be correlated
// with mitmproxy flows. Key material is never printed in full — only its
// length — to keep logs safe to share.
// Use only on apps you own or are authorised to test.
'use strict';

function hexPreview(bytes, max) {
  if (!bytes) return '<null>';
  var out = '';
  var n = Math.min(bytes.length, max || 16);
  for (var i = 0; i < n; i++) {
    out += ('0' + (bytes[i] & 0xff).toString(16)).slice(-2);
  }
  return out + (bytes.length > n ? '…(' + bytes.length + ' bytes)' : '');
}

Java.perform(function () {
  var Cipher = Java.use('javax.crypto.Cipher');
  Cipher.getInstance.overload('java.lang.String').implementation = function (transformation) {
    send('[crypto] Cipher.getInstance(' + transformation + ')');
    return this.getInstance(transformation);
  };
  Cipher.doFinal.overload('[B').implementation = function (input) {
    var result = this.doFinal(input);
    send('[crypto] Cipher.doFinal in=' + hexPreview(input) + ' out=' + hexPreview(result));
    return result;
  };

  var MessageDigest = Java.use('java.security.MessageDigest');
  MessageDigest.digest.overload('[B').implementation = function (input) {
    var result = this.digest(input);
    send('[crypto] MessageDigest(' + this.getAlgorithm() + ') in=' + hexPreview(input) + ' out=' + hexPreview(result, 32));
    return result;
  };

  var Mac = Java.use('javax.crypto.Mac');
  Mac.doFinal.overload('[B').implementation = function (input) {
    var result = this.doFinal(input);
    send('[crypto] Mac(' + this.getAlgorithm() + ') in=' + hexPreview(input) + ' out=' + hexPreview(result, 32));
    return result;
  };

  var SecretKeySpec = Java.use('javax.crypto.spec.SecretKeySpec');
  SecretKeySpec.$init.overload('[B', 'java.lang.String').implementation = function (key, algorithm) {
    send('[crypto] SecretKeySpec(' + algorithm + ', key length=' + key.length + ')');
    return this.$init(key, algorithm);
  };

  send('[crypto] hooks installed');
});
