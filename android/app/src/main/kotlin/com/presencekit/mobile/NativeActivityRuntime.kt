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


internal class NativeActivityRuntime(val activity: FlutterActivity) : android.content.ContextWrapper(activity) {
    internal val tag = "CompanionMainActivity"
    internal val settingsChannel = "presence_mobile/settings"
    internal val pickProfileImageRequest = 9101
    internal val pickUploadFileRequest = 9102
    internal val pickUploadImagesRequest = 9103
    internal val pickPdfFileRequest = 9104
    internal val exportThemeRequest = 9105
    internal var pendingThemeExport: MethodChannel.Result? = null
    internal var pendingThemeJson: String? = null
    internal var pendingImageExport: ByteArray? = null
    internal var pendingImagePickResult: MethodChannel.Result? = null
    internal var pendingFilePickResult: MethodChannel.Result? = null
    internal var pendingImagesPickResult: MethodChannel.Result? = null
    internal var pendingPdfPickResult: MethodChannel.Result? = null
    internal val ambientSensors by lazy {
        AmbientSensors(activity, getSharedPreferences(BackendSecurityPolicy.PREFS_NAME, Context.MODE_PRIVATE))
    }

    internal val voiceRecorder by lazy { VoiceRecorder(activity) }
    internal var ttsPlayer: MediaPlayer? = null
    internal var ttsAudioFile: File? = null


    internal fun handleSettingsMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val prefs = getSharedPreferences(BackendSecurityPolicy.PREFS_NAME, Context.MODE_PRIVATE)
        if (ChatOutboxStorage.dispatch(activity, call, result)) return
        if (MobileDeliveryChannel.dispatch(call, prefs, result)) return
        if (dispatchConnectionSettingsMethods(call, result)) return
        if (dispatchProfileSettingsMethods(call, result)) return
        if (dispatchCapabilitySettingsMethods(call, result)) return
        if (dispatchAppearanceSettingsMethods(call, result)) return
        result.notImplemented()
    }

}
