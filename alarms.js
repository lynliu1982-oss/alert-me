import { Capacitor, registerPlugin } from "@capacitor/core";

const ShijiAlarms = registerPlugin("ShijiAlarms");
const alarmLimit = 48;

function revision(item) {
  return JSON.stringify([item.id, item.title, item.alertDate, item.alertTime, item.repeat, item.repeatInterval || 1]);
}

export async function syncAlarms(planned, active, askPermission) {
  const desired = planned.filter(({ item }) => item.urgent).map(({ item, at }) => ({
    id: item.id + ":" + at,
    revision: revision(item),
    title: item.title,
    at
  }));
  try {
    const result = Capacitor.isPluginAvailable("ShijiAlarms")
      ? await ShijiAlarms.sync({
          alarms: desired.slice(0, alarmLimit),
          active: active.filter(item => item.urgent).map(revision),
          askPermission
        })
      : { state: "unsupported", scheduled: [] };
    const state = result.state === "ready" && result.scheduled.length < desired.length ? "partial" : result.state;
    return { scheduled: new Set(result.scheduled), state: result.cleanupPending
      ? (state === "permission" ? state : "cleanup")
      : (desired.length ? state : null) };
  } catch (error) {
    console.error(error);
    return { scheduled: new Set(), state: desired.length ? "partial" : null };
  }
}
