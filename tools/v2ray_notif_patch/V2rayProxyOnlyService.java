package dev.amirzr.flutter_v2ray_client.v2ray.services;

import android.app.Service;
import android.content.Intent;
import android.os.IBinder;
import android.util.Log;

import java.io.File;
import java.io.FileOutputStream;

import androidx.annotation.Nullable;

import dev.amirzr.flutter_v2ray_client.v2ray.core.V2rayCoreManager;
import dev.amirzr.flutter_v2ray_client.v2ray.interfaces.V2rayServicesListener;
import dev.amirzr.flutter_v2ray_client.v2ray.utils.AppConfigs;
import dev.amirzr.flutter_v2ray_client.v2ray.utils.V2rayConfig;

public class V2rayProxyOnlyService extends Service implements V2rayServicesListener {

    @Override
    public void onCreate() {
        super.onCreate();
        V2rayCoreManager.getInstance().setUpListener(this);
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        // Handle null intent case - can happen when service is restarted by system
        if (intent == null) {
            Log.w("V2rayProxyOnlyService", "onStartCommand called with null intent, stopping service");
            this.onDestroy();
            return START_NOT_STICKY;
        }

        AppConfigs.V2RAY_SERVICE_COMMANDS startCommand = (AppConfigs.V2RAY_SERVICE_COMMANDS) intent
                .getSerializableExtra("COMMAND");
        
        // Handle null command case
        if (startCommand == null) {
            Log.w("V2rayProxyOnlyService", "No command found in intent, stopping service");
            this.onDestroy();
            return START_NOT_STICKY;
        }

        if (startCommand.equals(AppConfigs.V2RAY_SERVICE_COMMANDS.START_SERVICE)) {
            try {
                File marker = new File(getApplicationContext().getFilesDir(), "jet_vpn_user_stop");
                if (marker.exists()) marker.delete();
            } catch (Exception ignored) {}
            try {
                getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                        .edit()
                        .remove("flutter.v2ray_user_stop")
                        .commit();
            } catch (Exception ignored) {}
            V2rayConfig v2rayConfig = (V2rayConfig) intent.getSerializableExtra("V2RAY_CONFIG");
            if (v2rayConfig == null) {
                Log.w("V2rayProxyOnlyService", "V2RAY_CONFIG is null, cannot start service");
                this.onDestroy();
                return START_NOT_STICKY;
            }
            if (V2rayCoreManager.getInstance().isV2rayCoreRunning()) {
                V2rayCoreManager.getInstance().stopCore();
            }
            if (V2rayCoreManager.getInstance().startCore(v2rayConfig)) {
                Log.i("V2rayProxyOnlyService", "onStartCommand success => v2ray core started.");
            } else {
                Log.e("V2rayProxyOnlyService", "Failed to start v2ray core");
                this.onDestroy();
                return START_NOT_STICKY;
            }
        } else if (startCommand.equals(AppConfigs.V2RAY_SERVICE_COMMANDS.STOP_SERVICE)) {
            boolean userInitiated = intent.getBooleanExtra("USER_INITIATED_DISCONNECT", false);
            if (userInitiated) {
                try {
                    getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                            .edit()
                            .putBoolean("flutter.v2ray_user_stop", true)
                            .commit();
                    Log.i("JET_VPN", "USER notif → prefs user_stop=true");
                } catch (Exception e) {
                    Log.w("JET_VPN", "prefs user_stop failed", e);
                }
                try {
                    File marker = new File(getApplicationContext().getFilesDir(), "jet_vpn_user_stop");
                    FileOutputStream fos = new FileOutputStream(marker);
                    fos.write("1".getBytes("UTF-8"));
                    fos.flush();
                    fos.close();
                    Log.i("JET_VPN", "USER notif → file jet_vpn_user_stop written");
                } catch (Exception e) {
                    Log.w("JET_VPN", "file user_stop failed", e);
                }
            } else {
                Log.i("JET_VPN", "STOP_SERVICE internal (no USER_INITIATED) — flag not set");
            }
            V2rayCoreManager.getInstance().stopCore();
            AppConfigs.V2RAY_CONFIG = null;
        } else if (startCommand.equals(AppConfigs.V2RAY_SERVICE_COMMANDS.MEASURE_DELAY)) {
            V2rayCoreManager.getInstance().updateNotificationText("در حال اندازه‌گیری پینگ...");
            new Thread(() -> {
                try {
                    Long delay = V2rayCoreManager.getInstance().getConnectedV2rayServerDelay();
                    String notificationText = delay != null && delay >= 0
                            ? "پینگ: " + delay + " ms"
                            : "پینگ ناموفق";
                    V2rayCoreManager.getInstance().updateNotificationText(notificationText);
                    String packageName = getPackageName();
                    Intent sendB = new Intent(packageName + ".CONNECTED_V2RAY_SERVER_DELAY");
                    sendB.setPackage(packageName);
                    sendB.putExtra("DELAY", String.valueOf(delay));
                    sendBroadcast(sendB);
                    Log.i("JET_VPN", "notification ping result=" + notificationText);
                } catch (Exception e) {
                    V2rayCoreManager.getInstance().updateNotificationText("پینگ ناموفق");
                    Log.w("V2rayProxyOnlyService", "Failed to measure or publish notification ping", e);
                }
            }, "MEASURE_CONNECTED_V2RAY_SERVER_DELAY").start();
        } else {
            Log.w("V2rayProxyOnlyService", "Unknown command received, stopping service");
            this.onDestroy();
            return START_NOT_STICKY;
        }
        return START_STICKY;
    }

    @Override
    public void onDestroy() {
        super.onDestroy();
    }

    @Nullable
    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    @Override
    public boolean onProtect(int socket) {
        return true;
    }

    @Override
    public Service getService() {
        return this;
    }

    @Override
    public void startService() {
        // ignore
    }

    @Override
    public void stopService() {
        try {
            stopSelf();
        } catch (Exception e) {
            // ignore
        }
    }
}
