package com.presencekit.mobile

import android.Manifest
import android.app.NotificationManager
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import android.text.TextUtils
import android.util.Log
import android.util.Base64
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import org.json.JSONObject


internal fun NativeActivityRuntime.dispatchAppearanceSettingsMethods(call: MethodCall, result: MethodChannel.Result): Boolean {
    val prefs = getSharedPreferences(BackendSecurityPolicy.PREFS_NAME, Context.MODE_PRIVATE)
    when (call.method) {
                    "setAppearancePrefs" -> {
                        call.argument<Number>("dreamNarrationColor")?.let { prefs.edit().putLong("dreamNarrationColor", it.toLong()).apply() }
                        call.argument<Number>("dreamChatColor")?.let { prefs.edit().putLong("dreamChatColor", it.toLong()).apply() }
                        call.argument<Number>("dreamActionColor")?.let { prefs.edit().putLong("dreamActionColor", it.toLong()).apply() }
                        val fontSize = call.argument<Number>("fontSize")?.toFloat()?.coerceIn(14f, 20f) ?: 16f
                        prefs.edit()
                            .putBoolean("infoStrip", call.argument<Boolean>("infoStrip") ?: true)
                            .putFloat("dreamNarrationSize", call.argument<Number>("dreamNarrationSize")?.toFloat()?.coerceIn(12f, 28f) ?: 16f)
                            .putFloat("dreamChatSize", call.argument<Number>("dreamChatSize")?.toFloat()?.coerceIn(12f, 28f) ?: 16f)
                            .putFloat("dreamDescriptionOpacity", call.argument<Number>("dreamDescriptionOpacity")?.toFloat()?.coerceIn(0f, 1f) ?: .65f)
                            .putFloat("dreamActionSize", call.argument<Number>("dreamActionSize")?.toFloat()?.coerceIn(12f, 28f) ?: 16f)
                            .putBoolean("showToolActivity", call.argument<Boolean>("showToolActivity") ?: true)
                            .putBoolean("showReasoning", call.argument<Boolean>("showReasoning") ?: true)
                            .putBoolean("expandReasoning", call.argument<Boolean>("expandReasoning") ?: false)
                            .putString("calendarPalette", call.argument<String>("calendarPalette") ?: "jade")
                            .putFloat("reasoningOpacity", call.argument<Number>("reasoningOpacity")?.toFloat()?.coerceIn(0f, 1f) ?: 0.85f)
                            .putFloat("fontSize", fontSize)
                            .putBoolean("showYouAvatar", call.argument<Boolean>("showYouAvatar") ?: false)
                            .putBoolean("showChatTime", call.argument<Boolean>("showChatTime") ?: true)
                            .putBoolean("nightSilent", call.argument<Boolean>("nightSilent") ?: true)
                            .apply()
                        result.success(null)
                    }
                    "playTtsAudio" -> {
                        val audioB64 = call.argument<String>("audioB64").orEmpty()
                        if (audioB64.isBlank()) result.error("empty_audio", "Audio payload is empty", null)
                        else playTtsAudio(audioB64, result)
                    }
                    // ── W9：传感器上报 ────────────────────────────────────────────
                    "readBatteryPercent" -> {
                        result.success(SensorAccess.readBatteryPercent(this))
                    }
                    "readBatteryStatus" -> {
                        result.success(SensorAccess.readBatteryStatus(this))
                    }
                    "hasActivityRecognitionPermission" -> {
                        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) ==
                                PackageManager.PERMISSION_GRANTED
                        } else {
                            true
                        }
                        result.success(granted)
                    }
                    "requestActivityRecognitionPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            activity.requestPermissions(
                                arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
                                2403,
                            )
                        }
                        result.success(null)
                    }
                    "readTodaySteps" -> {
                        SensorAccess.readTodaySteps(this, prefs, 2500L) { steps ->
                            result.success(steps)
                        }
                    }

        else -> return false
    }
    return true
}
