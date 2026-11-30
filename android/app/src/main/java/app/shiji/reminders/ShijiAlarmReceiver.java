package app.shiji.reminders;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Build;
import android.util.Log;
import androidx.core.content.ContextCompat;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;
import java.util.Map;
import java.util.Set;

public class ShijiAlarmReceiver extends BroadcastReceiver {
    private static final String FIRE = "app.shiji.reminders.ALARM_FIRE";
    static final String STOP = "app.shiji.reminders.ALARM_STOP";

    private static SharedPreferences store(Context context) {
        return context.getSharedPreferences("shiji-alarms", Context.MODE_PRIVATE);
    }

    static boolean canSchedule(Context context) {
        AlarmManager manager = context.getSystemService(AlarmManager.class);
        return Build.VERSION.SDK_INT < 31 || manager.canScheduleExactAlarms();
    }

    private static PendingIntent event(Context context, String id) {
        Intent intent = new Intent(context, ShijiAlarmReceiver.class).setAction(FIRE)
            .setData(Uri.parse("shiji-alarm://fire").buildUpon().appendPath(id).build());
        return PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE);
    }

    private static void schedule(Context context, String id, long at) {
        PendingIntent app = PendingIntent.getActivity(context, 0,
            new Intent(context, MainActivity.class), PendingIntent.FLAG_IMMUTABLE);
        context.getSystemService(AlarmManager.class).setAlarmClock(
            new AlarmManager.AlarmClockInfo(at, app), event(context, id));
    }

    static synchronized JSONArray sync(Context context, Map<String, JSONObject> desired,
                                       Set<String> active, boolean canSchedule) {
        SharedPreferences prefs = store(context);
        AlarmManager manager = context.getSystemService(AlarmManager.class);
        for (String id : prefs.getAll().keySet()) {
            if (!desired.containsKey(id) || !canSchedule) {
                manager.cancel(event(context, id));
                prefs.edit().remove(id).commit();
            }
        }

        String ringing = ShijiAlarmService.currentRevision;
        if (ringing != null && !active.contains(ringing)) {
            context.stopService(new Intent(context, ShijiAlarmService.class));
        }

        JSONArray scheduled = new JSONArray();
        if (!canSchedule) return scheduled;
        for (Map.Entry<String, JSONObject> entry : desired.entrySet()) {
            String id = entry.getKey();
            JSONObject alarm = entry.getValue();
            try {
                // Re-register the same PendingIntent so alarms recover if permission was restored.
                if (!prefs.edit().putString(id, alarm.toString()).commit()) continue;
                schedule(context, id, alarm.optLong("at"));
                scheduled.put(id);
            } catch (SecurityException error) {
                prefs.edit().remove(id).commit();
                Log.w("ShijiAlarms", "Could not schedule alarm", error);
            }
        }
        return scheduled;
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        synchronized (ShijiAlarmReceiver.class) {
            if (Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction())) {
                restore(context);
                return;
            }
            if (!FIRE.equals(intent.getAction()) || intent.getData() == null) return;
            String id = intent.getData().getLastPathSegment();
            String data = store(context).getString(id, null);
            if (data == null) return;
            store(context).edit().remove(id).commit();
            try {
                JSONObject alarm = new JSONObject(data);
                Intent sound = new Intent(context, ShijiAlarmService.class)
                    .putExtra("title", alarm.optString("title"))
                    .putExtra("revision", alarm.optString("revision"));
                ContextCompat.startForegroundService(context, sound);
            } catch (JSONException | IllegalStateException | SecurityException error) {
                Log.e("ShijiAlarms", "Could not start alarm sound", error);
            }
        }
    }

    private static void restore(Context context) {
        if (!canSchedule(context)) return;
        SharedPreferences prefs = store(context);
        long now = System.currentTimeMillis();
        for (String id : prefs.getAll().keySet()) {
            try {
                long at = new JSONObject(prefs.getString(id, "")).optLong("at");
                if (at > now) schedule(context, id, at);
                else prefs.edit().remove(id).commit();
            } catch (JSONException | SecurityException error) {
                Log.w("ShijiAlarms", "Could not restore alarm", error);
            }
        }
    }
}
