package app.shiji.reminders;

import android.app.NotificationManager;
import com.getcapacitor.JSArray;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import org.json.JSONArray;
import org.json.JSONObject;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;

@CapacitorPlugin(name = "ShijiAlarms")
public class ShijiAlarmsPlugin extends Plugin {
    @PluginMethod
    public void sync(PluginCall call) {
        JSArray alarms = call.getArray("alarms", new JSArray());
        JSArray active = call.getArray("active", new JSArray());
        Map<String, JSONObject> desired = new HashMap<>();
        Set<String> revisions = new HashSet<>();

        for (int index = 0; index < alarms.length(); index++) {
            JSONObject alarm = alarms.optJSONObject(index);
            if (alarm != null && alarm.optLong("at") > System.currentTimeMillis()) {
                desired.put(alarm.optString("id"), alarm);
            }
        }
        for (int index = 0; index < active.length(); index++) {
            revisions.add(active.optString(index));
        }

        boolean exact = ShijiAlarmReceiver.canSchedule(getContext());
        NotificationManager manager = getContext().getSystemService(NotificationManager.class);
        boolean notifications = manager.areNotificationsEnabled();
        String state = !exact ? "exact" : !notifications ? "permission" : "ready";
        JSONArray scheduled = ShijiAlarmReceiver.sync(getContext(), desired, revisions, exact && notifications);
        if ("ready".equals(state) && scheduled.length() < desired.size()) state = "partial";
        call.resolve(new JSObject().put("state", state).put("scheduled", scheduled));
    }
}
