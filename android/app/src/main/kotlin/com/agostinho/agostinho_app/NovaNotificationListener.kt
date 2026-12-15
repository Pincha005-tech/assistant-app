package com.agostinho.agostinho_app

import android.app.Notification
import android.content.ContentValues
import android.content.pm.PackageManager
import android.database.sqlite.SQLiteDatabase
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.io.File

/**
 * Collecte les notifications des applications autorisées et les écrit dans la
 * base SQLite de Nova (table captured_notifications, créée par Flutter).
 *
 * Garde-fous :
 *  - ce service ne reçoit rien tant que l'utilisateur n'a pas activé
 *    « Accès aux notifications » pour Nova dans les réglages Android ;
 *  - rien n'est enregistré si l'interrupteur de collecte est éteint dans Nova ;
 *  - seules les sources activées sont enregistrées (WhatsApp, Gmail, SMS) ;
 *  - il ne répond à aucune notification, n'en ferme aucune, n'envoie rien.
 */
class NovaNotificationListener : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        try {
            capture(sbn)
        } catch (_: Exception) {
            // Une notification illisible ne doit jamais faire tomber le service.
        }
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        // Android peut déconnecter le service ; on demande à se reconnecter.
        try {
            requestRebind(android.content.ComponentName(this, NovaNotificationListener::class.java))
        } catch (_: Exception) {
        }
    }

    private fun capture(sbn: StatusBarNotification) {
        val source = sourceOf(sbn.packageName) ?: return
        val notification = sbn.notification ?: return
        // On ignore les résumés de groupe et les notifications permanentes.
        if (notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        if (sbn.isOngoing) return

        val extras = notification.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val text = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
            ?: ""
        val body = text.trim()
        if (title.isEmpty() && body.isEmpty()) return

        val file = File(filesDir, DB_NAME)
        if (!file.exists()) return // Nova n'a pas encore créé sa base.

        val db = SQLiteDatabase.openDatabase(file.path, null, SQLiteDatabase.OPEN_READWRITE)
        try {
            db.rawQuery("PRAGMA busy_timeout = 4000", null).use { it.moveToFirst() }
            if (!collectionAllowed(db, source)) return

            val dedupeKey = listOf(
                sbn.packageName, sbn.id.toString(), sbn.tag ?: "",
                notification.`when`.toString(), title, body,
            ).joinToString("|")
            val values = ContentValues().apply {
                put("id", dedupeKey)
                put("package", sbn.packageName)
                put("source", source)
                put("app_label", appLabel(sbn.packageName))
                put("sender", title)
                put("body", body)
                put("category", notification.category ?: "message")
                put("received_at", sbn.postTime)
            }
            // IGNORE : une même notification reçue deux fois n'est stockée qu'une fois.
            db.insertWithOnConflict("captured_notifications", null, values, SQLiteDatabase.CONFLICT_IGNORE)
        } finally {
            db.close()
        }
    }

    /** Lit les réglages écrits par Nova (table settings). */
    private fun collectionAllowed(db: SQLiteDatabase, source: String): Boolean {
        var collect = false
        var sources: String? = null
        db.rawQuery(
            "SELECT key, value FROM settings WHERE key IN ('notif_collect', 'notif_sources')",
            null,
        ).use { cursor ->
            while (cursor.moveToNext()) {
                when (cursor.getString(0)) {
                    "notif_collect" -> collect = cursor.getString(1) == "1"
                    "notif_sources" -> sources = cursor.getString(1)
                }
            }
        }
        if (!collect) return false
        // Sans réglage enregistré, toutes les sources connues sont permises.
        val enabled = sources?.split(",")?.map { it.trim() } ?: return true
        return enabled.contains(source)
    }

    private fun sourceOf(packageName: String): String? = when (packageName) {
        "com.whatsapp", "com.whatsapp.w4b" -> "whatsapp"
        "com.google.android.gm" -> "gmail"
        "com.google.android.apps.messaging",
        "com.android.mms",
        "com.samsung.android.messaging" -> "sms"
        else -> null
    }

    private fun appLabel(packageName: String): String = try {
        val info = packageManager.getApplicationInfo(packageName, 0)
        packageManager.getApplicationLabel(info).toString()
    } catch (_: PackageManager.NameNotFoundException) {
        packageName
    }

    companion object {
        private const val DB_NAME = "assistant.sqlite"
    }
}
