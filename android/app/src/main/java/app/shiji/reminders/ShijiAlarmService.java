package app.shiji.reminders;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.util.Log;
import androidx.core.app.NotificationCompat;
import java.io.IOException;

public class ShijiAlarmService extends Service {
    private static final String CHANNEL = "shiji_ringing_alarms";
    private static final int NOTIFICATION = 1300000000;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Runnable timeout = () -> stopSelf();
    private MediaPlayer player;
    static volatile String currentRevision;

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent == null || ShijiAlarmReceiver.STOP.equals(intent.getAction())) {
            stopSelf();
            return START_NOT_STICKY;
        }
        currentRevision = intent.getStringExtra("revision");
        startForeground(NOTIFICATION, notification(intent.getStringExtra("title")));
        if (player == null) startSound();
        handler.removeCallbacks(timeout);
        handler.postDelayed(timeout, 5 * 60 * 1000L);
        return START_NOT_STICKY;
    }

    private Notification notification(String title) {
        if (Build.VERSION.SDK_INT >= 26) {
            NotificationChannel channel = new NotificationChannel(CHANNEL, "紧急闹钟", NotificationManager.IMPORTANCE_HIGH);
            channel.setSound(null, null);
            getSystemService(NotificationManager.class).createNotificationChannel(channel);
        }
        PendingIntent stop = PendingIntent.getService(this, 0,
            new Intent(this, ShijiAlarmService.class).setAction(ShijiAlarmReceiver.STOP),
            PendingIntent.FLAG_IMMUTABLE);
        PendingIntent open = PendingIntent.getActivity(this, 0, new Intent(this, MainActivity.class),
            PendingIntent.FLAG_IMMUTABLE);
        return new NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText("紧急提醒 · 闹钟正在响铃")
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(open)
            .setOngoing(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .addAction(0, "停止闹钟", stop)
            .build();
    }

    private void startSound() {
        MediaPlayer sound = new MediaPlayer();
        try {
            Uri ringtone = RingtoneManager.getActualDefaultRingtoneUri(this, RingtoneManager.TYPE_ALARM);
            if (ringtone == null) ringtone = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE);
            sound.setAudioAttributes(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build());
            sound.setDataSource(this, ringtone);
            sound.setLooping(true);
            sound.setOnPreparedListener(MediaPlayer::start);
            sound.prepareAsync();
            player = sound;
        } catch (IOException | RuntimeException error) {
            sound.release();
            Log.e("ShijiAlarms", "Could not play alarm sound", error);
        }
    }

    @Override
    public void onDestroy() {
        handler.removeCallbacks(timeout);
        if (player != null) player.release();
        currentRevision = null;
        stopForeground(STOP_FOREGROUND_REMOVE);
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) { return null; }
}
