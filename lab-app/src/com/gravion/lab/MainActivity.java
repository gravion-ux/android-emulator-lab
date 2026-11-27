package com.gravion.lab;

import android.app.Activity;
import android.os.Bundle;
import android.util.Log;
import android.widget.TextView;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

import javax.crypto.Cipher;
import javax.crypto.spec.SecretKeySpec;

/**
 * Minimal lab app used as the smoke-test / deep-test target.
 * On launch it performs one AES operation and one SHA-256 digest so the
 * Frida crypto hooks have observable activity, and logs a marker line
 * that CI greps from logcat.
 */
public class MainActivity extends Activity {

    private static final String TAG = "GravionLab";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        TextView view = new TextView(this);
        view.setText("Gravion Lab — deep test target");
        view.setTextSize(20);
        setContentView(view);

        runCryptoProbe();
        Log.i(TAG, "LAB_APP_READY");
    }

    private void runCryptoProbe() {
        try {
            byte[] key = new byte[16];
            for (int i = 0; i < key.length; i++) {
                key[i] = (byte) i;
            }
            Cipher cipher = Cipher.getInstance("AES/ECB/PKCS5Padding");
            cipher.init(Cipher.ENCRYPT_MODE, new SecretKeySpec(key, "AES"));
            byte[] out = cipher.doFinal("gravion-lab-probe".getBytes(StandardCharsets.UTF_8));
            Log.i(TAG, "AES probe bytes: " + out.length);

            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest("gravion-lab".getBytes(StandardCharsets.UTF_8));
            Log.i(TAG, "SHA-256 probe bytes: " + hash.length);
        } catch (Exception e) {
            Log.e(TAG, "crypto probe failed", e);
        }
    }
}
