import { Capacitor, registerPlugin } from "@capacitor/core";

const ShijiAlarms = registerPlugin("ShijiAlarms");
const alarmLimit = 48;

function revision(item) {
  return JSON.stringify([item.id, item.title, item.alertDate, item.alertTime, item.repeat, item.repeatInterval || 1]);
}

export async function syncAlarms(planned, active, askPermission) {
  const firstAlarms = [];
  const laterAlarms = [];
  const seen = new Set();
  for (const { item, at } of planned) {
    if (!item.urgent) continue;
    const alarm = { id: item.id + ":" + at, revision: revision(item), title: item.title, at };
    if (seen.has(item.id)) laterAlarms.push(alarm);
    else {
      firstAlarms.push(alarm);
      seen.add(item.id);
    }
  }
  const desired = firstAlarms.concat(laterAlarms);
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
      ? "cleanup"
      : (desired.length ? state : null) };
  } catch (error) {
    console.error(error);
    return { scheduled: new Set(), state: "cleanup" };
  }
}
