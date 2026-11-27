// root-check-bypass.js — lab-only Frida script.
// Hides common root indicators (su binaries, test-keys build tags,
// RootBeer-style file checks) so lab builds run on the rooted emulator.
// Use only on apps you own or are authorised to test.
'use strict';

Java.perform(function () {
  var File = Java.use('java.io.File');
  var suspiciousPaths = [
    '/system/app/Superuser.apk', '/sbin/su', '/system/bin/su',
    '/system/xbin/su', '/data/local/xbin/su', '/data/local/bin/su',
    '/system/sd/xbin/su', '/system/bin/failsafe/su', '/data/local/su',
    '/su/bin/su', '/system/xbin/busybox', '/system/bin/.ext/.su'
  ];

  File.exists.implementation = function () {
    var path = this.getAbsolutePath();
    if (suspiciousPaths.indexOf(path) !== -1) {
      send('[root-check] File.exists hidden: ' + path);
      return false;
    }
    return this.exists();
  };

  // Runtime.exec("su") style probes.
  var Runtime = Java.use('java.lang.Runtime');
  Runtime.exec.overloads.forEach(function (overload) {
    overload.implementation = function () {
      var arg = String(arguments[0]);
      if (arg.indexOf('su') === 0 || arg.indexOf('/su') !== -1) {
        send('[root-check] Runtime.exec blocked: ' + arg);
        throw Java.use('java.io.IOException').$new('Permission denied');
      }
      return overload.apply(this, arguments);
    };
  });

  // Build.TAGS "test-keys" is a classic emulator/root signal.
  try {
    var Build = Java.use('android.os.Build');
    Build.TAGS.value = 'release-keys';
    send('[root-check] Build.TAGS set to release-keys');
  } catch (e) {
    send('[root-check] Build.TAGS hook failed: ' + e);
  }

  send('[root-check] hooks installed');
});
