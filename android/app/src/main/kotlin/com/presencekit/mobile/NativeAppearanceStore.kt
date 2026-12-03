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



    internal fun NativeActivityRuntime.characterSlot(call: MethodCall): String {
        return call.argument<String>("characterId")?.trim().orEmpty()
    }

    internal fun NativeActivityRuntime.profileDisplayNameKey(slot: String): String {
        return if (slot.isEmpty()) "profileDisplayName" else "profileDisplayName.$slot"
    }

    internal fun NativeActivityRuntime.loadProfileDisplayName(
        prefs: android.content.SharedPreferences,
        slot: String,
    ): String? {
        val key = profileDisplayNameKey(slot)
        if (prefs.contains(key)) return prefs.getString(key, null)
        if (slot.isEmpty()) return null
        if (prefs.getBoolean("profileNameMigrated", false)) return null
        val legacy = prefs.getString("profileDisplayName", null)
        val editor = prefs.edit().putBoolean("profileNameMigrated", true)
        if (!legacy.isNullOrBlank()) editor.putString(key, legacy)
        editor.apply()
        return legacy
    }

    internal fun NativeActivityRuntime.saveProfileDisplayName(
        prefs: android.content.SharedPreferences,
        slot: String,
        value: String,
    ) {
        val editor = prefs.edit()
        val key = profileDisplayNameKey(slot)
        if (value.isBlank()) editor.remove(key) else editor.putString(key, value)
        if (slot.isNotEmpty()) editor.putBoolean("profileNameMigrated", true)
        editor.apply()
    }

    // Local Reality session character keyed by backend origin + owner.
    // Independent of server active_character; empty clears the slot.

    internal fun NativeActivityRuntime.sessionCharacterScopeKey(origin: String?, owner: String?): String {
        val scopedOrigin = BackendSecurityPolicy.originFor(origin.orEmpty())
            ?: origin?.trim().orEmpty()
        val scopedOwner = owner?.trim().orEmpty()
        return "sessionCharacterId.$scopedOrigin|$scopedOwner"
    }

    internal fun NativeActivityRuntime.sessionCharacterId(
        prefs: android.content.SharedPreferences,
        origin: String?,
        owner: String?,
    ): String? {
        val key = sessionCharacterScopeKey(origin, owner)
        return prefs.getString(key, null)?.trim()?.ifEmpty { null }
    }

    internal fun NativeActivityRuntime.setSessionCharacterId(
        prefs: android.content.SharedPreferences,
        origin: String?,
        owner: String?,
        characterId: String?,
    ) {
        val key = sessionCharacterScopeKey(origin, owner)
        val value = characterId?.trim().orEmpty()
        val editor = prefs.edit()
        if (value.isEmpty()) editor.remove(key) else editor.putString(key, value)
        editor.apply()
    }

    internal fun NativeActivityRuntime.avatarFile(slot: String = ""): File {
        val safe = slot.filter { ch ->
            ch.isLetterOrDigit() || ch == '_' || ch == '-' || ch == '.'
        }.take(64)
        return if (safe.isEmpty()) File(filesDir, "profile_avatar.png")
        else File(filesDir, "profile_avatar_$safe.png")
    }

    internal fun NativeActivityRuntime.loadProfileAvatar(
        prefs: android.content.SharedPreferences,
        slot: String,
    ): ByteArray? {
        val file = avatarFile(slot)
        if (file.exists()) {
            val bytes = file.readBytes()
            if (slot.isNotEmpty()) avatarFile("").writeBytes(bytes)
            return bytes
        }
        if (slot.isEmpty()) return null
        if (!prefs.getBoolean("profileAvatarMigrated", false)) {
            val legacy = avatarFile("")
            if (legacy.exists()) {
                legacy.copyTo(file, overwrite = false)
                prefs.edit().putBoolean("profileAvatarMigrated", true).apply()
                return file.readBytes()
            }
            prefs.edit().putBoolean("profileAvatarMigrated", true).apply()
        }
        avatarFile("").delete()
        return null
    }

    internal fun NativeActivityRuntime.saveProfileAvatar(bytes: ByteArray, slot: String): Boolean {
        return runCatching {
            avatarFile(slot).writeBytes(bytes)
            if (slot.isNotEmpty()) avatarFile("").writeBytes(bytes)
            true
        }.getOrDefault(false)
    }

    internal fun NativeActivityRuntime.deleteProfileAvatar(slot: String) {
        avatarFile(slot).delete()
        if (slot.isNotEmpty()) avatarFile("").delete()
    }

    internal fun NativeActivityRuntime.chatBackgroundFile(): File {
        return File(filesDir, "chat_background.png")
    }

    internal fun NativeActivityRuntime.dreamBackgroundFile(): File = File(filesDir, "dream_background.png")
