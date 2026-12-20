import { Capacitor, registerPlugin } from "@capacitor/core";
import { LocalNotifications } from "@capacitor/local-notifications";
import { syncAlarms } from "./alarms.js";

import { attachReviewKit } from "./review-kit.js";

if (Capacitor.getPlatform() === "ios") {
  const review = registerPlugin("ReviewKit");
  window.attachReviewKit = (before, locale) => attachReviewKit(review, before, locale);
}

const maxPending = 60;
const chinaOffset = 8 * 60 * 60 * 1000;
const idBase = 1400000000;
let queue = Promise.resolve();

function notificationTimes(item, now) {
  const date = new Date(item.alertDate + "T" + item.alertTime + ":00Z");
  if (!Number.isFinite(date.valueOf())) return [];
  const year = date.getUTCFullYear();
  const month = date.getUTCMonth();
  const day = date.getUTCDate();
  const time = date.valueOf() - Date.UTC(year, month, day);
  const times = [];
  const upcoming = new Date(now + chinaOffset);
  const daysElapsed = Math.floor((now + chinaOffset - date.valueOf()) / 86400000);
  const monthsElapsed = (upcoming.getUTCFullYear() - year) * 12 + upcoming.getUTCMonth() - month;
  const interval = Number.isInteger(item.repeatInterval) && item.repeatInterval > 0 ? item.repeatInterval : 1;
  const hourMs = 60 * 60 * 1000;
  if (item.repeat === "hour") {
    const startsAt = date.valueOf() - chinaOffset;
    const step = interval * hourMs;
    const first = Math.max(0, Math.floor((now - startsAt) / step) + 1);
    return Array.from({ length: 12 }, (_, index) => startsAt + (first + index) * step);
  }
  const elapsed = ({
    day: daysElapsed,
    week: Math.floor(daysElapsed / 7),
    month: monthsElapsed,
    year: upcoming.getUTCFullYear() - year
  })[item.repeat] ?? 0;
  const first = Math.max(0, Math.floor(elapsed / interval));

  for (let index = first; index < first + 60 && times.length < 12; index++) {
    const offset = index * interval;
    const targetMonth = month + (item.repeat === "month" ? offset : 0);
    const targetYear = year + (item.repeat === "year" ? offset : 0);
    const lastDay = new Date(Date.UTC(targetYear, targetMonth + 1, 0)).getUTCDate();
    const dayOffset = item.repeat === "day" ? offset : item.repeat === "week" ? offset * 7 : 0;
    const timestamp = Date.UTC(targetYear, targetMonth, Math.min(day, lastDay) + dayOffset) + time - chinaOffset;
    if (timestamp > now) times.push(timestamp);
    if (!["day", "week", "month", "year"].includes(item.repeat)) break;
  }
  return times;
}

async function sync(items, askPermission) {
  const now = Date.now();
  const active = items.filter(item => !item.example && !item.paused && !item.done);
  const occurrences = active.flatMap(item =>
    notificationTimes(item, now).map(at => ({ item, at }))
  ).sort((a, b) => a.at - b.at);
  const alarm = await syncAlarms(occurrences, active, askPermission);
  const android = Capacitor.getPlatform() === "android";
  let permission = await LocalNotifications.checkPermissions();
  if (android && occurrences.length && askPermission && permission.display !== "granted") {
    permission = await LocalNotifications.requestPermissions();
  }
  const planned = occurrences.filter(({ item, at }) => !alarm.scheduled.has(item.id + ":" + at));
  if (!android && planned.length && askPermission && permission.display !== "granted") {
    permission = await LocalNotifications.requestPermissions();
  }
  const status = notification => {
    const alarmByItem = Object.create(null);
    for (const { item, at } of occurrences) {
      if (!(item.id in alarmByItem)) alarmByItem[item.id] = alarm.scheduled.has(item.id + ":" + at);
    }
    return {
      notification,
      alarm: alarm.state,
      usedAlarm: alarm.scheduled.size > 0,
      alarmCount: alarm.scheduled.size,
      alarmByItem
    };
  };

  const pending = (await LocalNotifications.getPending()).notifications
    .filter(({ id }) => id >= idBase && id < idBase + maxPending);
  const canSchedule = planned.length > 0 && permission.display === "granted";
  const exact = !android || (canSchedule &&
    (await LocalNotifications.checkExactNotificationSetting()).exact_alarm === "granted");
  const notifications = canSchedule
    ? planned.filter(({ at }) => at > Date.now()).slice(0, maxPending).map(({ item, at }, index) => ({
        id: idBase + index,
        title: item.title,
        body: item.location ? "地点：" + item.location : "到提醒时间了",
        extra: { reminderID: item.id, at, exact },
        foreground: true,
        isExactNotification: exact,
        schedule: { at: new Date(at), allowWhileIdle: true }
      }))
    : [];
  const unchanged = new Set();
  const obsolete = pending.filter(current => {
    const desired = notifications[current.id - idBase];
    if (desired && current.title === desired.title && current.body === desired.body &&
        current.extra?.reminderID === desired.extra.reminderID &&
        current.extra?.at === desired.extra.at && current.extra?.exact === desired.extra.exact) {
      unchanged.add(current.id);
      return false;
    }
    return true;
  });
  if (obsolete.length) await LocalNotifications.cancel({ notifications: obsolete.map(({ id }) => ({ id })) });
  if (!planned.length) return status("empty");
  if (!canSchedule) return status("permission");
  if (!notifications.length) return status("empty");
  const missing = notifications.filter(({ id }) => !unchanged.has(id));
  const result = missing.length ? await LocalNotifications.schedule({ notifications: missing }) : {};
  return status(exact && !result.warning ? "scheduled" : "inexact");
}

if (Capacitor.isNativePlatform()) {
  window.shijiNotifications = {
    sync(items, askPermission = false) {
      const snapshot = items.map(item => ({ ...item }));
      const work = queue.then(() => sync(snapshot, askPermission));
      queue = work.catch(() => {});
      return work;
    },
    openExactSettings: Capacitor.getPlatform() === "android"
      ? () => LocalNotifications.changeExactNotificationSetting()
      : undefined
  };
}

if (Capacitor.getPlatform() === "ios") {
  const calendar = registerPlugin("ShijiCalendar");
  let calendarQueue = Promise.resolve();
  window.shijiCalendar = {
    sync(events, askPermission, removed = []) {
      const work = calendarQueue.then(() => calendar.sync({ events, askPermission, removed }));
      calendarQueue = work.catch(() => {});
      return work;
    },
    openSettings: () => calendar.openSettings()
  };
} else if (Capacitor.getPlatform() === "android" && Capacitor.isPluginAvailable("ShijiAlarms")) {
  const native = registerPlugin("ShijiAlarms");
  window.shijiCalendarEditor = { open: event => native.openCalendar(event) };
}

if (Capacitor.getPlatform() === "ios" && Capacitor.isPluginAvailable("ShijiAlarms")) {
  const alarms = registerPlugin("ShijiAlarms");
  window.shijiAlarmAccess = {
    requestAccess: () => alarms.requestAccess(),
    recentAdditions: () => alarms.recentAdditions(),
    openSettings: () => alarms.openSettings()
  };
}
