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



    internal fun NativeActivityRuntime.playTtsAudio(audioB64: String, result: MethodChannel.Result) {
        try {
            val audio = Base64.decode(audioB64, Base64.DEFAULT)
            ttsPlayer?.release()
            ttsAudioFile?.delete()
            val file = File(cacheDir, "mobile-tts.wav")
            file.writeBytes(audio)
            ttsAudioFile = file
            val player = MediaPlayer()
            ttsPlayer = player
            player.setDataSource(file.absolutePath)
            player.setOnPreparedListener {
                it.start()
                result.success(true)
            }
            player.setOnCompletionListener {
                it.release()
                if (ttsPlayer === it) ttsPlayer = null
            }
            player.setOnErrorListener { failed, _, _ ->
                failed.release()
                if (ttsPlayer === failed) ttsPlayer = null
                result.error("tts_playback", "Unable to play synthesized audio", null)
                true
            }
            player.prepareAsync()
        } catch (error: Exception) {
            result.error("tts_playback", error.message ?: "Unable to prepare synthesized audio", null)
        }
    }

    internal fun NativeActivityRuntime.handleActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == pickProfileImageRequest) {
            val callback = pendingImagePickResult
            pendingImagePickResult = null
            if (callback == null) {

                return
            }
            if (resultCode != android.app.Activity.RESULT_OK || data?.data == null) {
                callback.success(null)
                return
            }
            val uri = data.data ?: run {
                callback.success(null)
                return
            }
            val bytes = runCatching {
                contentResolver.openInputStream(uri)?.use { it.readBytes() }
            }.getOrNull()
            callback.success(bytes)
            return
        }
        if (requestCode == exportThemeRequest) {
            val callback = pendingThemeExport
            val json = pendingThemeJson
            val bytes = pendingImageExport ?: json?.toByteArray(Charsets.UTF_8)
            pendingImageExport = null
            pendingThemeExport = null
            pendingThemeJson = null
            val uri = data?.data
            val success = resultCode == android.app.Activity.RESULT_OK && uri != null && bytes != null && runCatching {
                contentResolver.openOutputStream(uri!!, "wt")?.use { it.write(bytes!!) } != null
            }.getOrDefault(false)
            callback?.success(success)
            return
        }
        if (requestCode == pickUploadFileRequest) {
            val callback = pendingFilePickResult
            pendingFilePickResult = null
            if (callback == null) {

                return
            }
            if (resultCode != android.app.Activity.RESULT_OK || data?.data == null) {
                callback.success(null)
                return
            }
            val uri = data.data ?: run {
                callback.success(null)
                return
            }
            val bytes = runCatching {
                contentResolver.openInputStream(uri)?.use { it.readBytes() }
            }.getOrNull()
            if (bytes == null) {
                callback.success(null)
                return
            }
            callback.success(
                mapOf(
                    "name" to displayNameFor(uri),
                    "bytes" to bytes,
                ),
            )
            return
        }
        if (requestCode == pickPdfFileRequest) {
            val callback = pendingPdfPickResult
            pendingPdfPickResult = null
            if (callback == null) {

                return
            }
            if (resultCode != android.app.Activity.RESULT_OK || data?.data == null) {
                callback.success(null)
                return
            }
            val uri = data.data ?: run {
                callback.success(null)
                return
            }
            val bytes = runCatching {
                contentResolver.openInputStream(uri)?.use { it.readBytes() }
            }.getOrNull()
            if (bytes == null) {
                callback.success(null)
                return
            }
            callback.success(
                mapOf(
                    "name" to displayNameFor(uri),
                    "bytes" to bytes,
                ),
            )
            return
        }
        if (requestCode == pickUploadImagesRequest) {
            val callback = pendingImagesPickResult
            pendingImagesPickResult = null
            if (callback == null) {

                return
            }
            if (resultCode != android.app.Activity.RESULT_OK || data == null) {
                callback.success(null)
                return
            }
            val uris = mutableListOf<Uri>()
            data.clipData?.let { clip ->
                for (index in 0 until clip.itemCount) {
                    clip.getItemAt(index).uri?.let { uris.add(it) }
                }
            }
            data.data?.let { uri ->
                if (!uris.contains(uri)) uris.add(uri)
            }
            val files = uris.mapNotNull { uri ->
                val bytes = runCatching {
                    contentResolver.openInputStream(uri)?.use { it.readBytes() }
                }.getOrNull() ?: return@mapNotNull null
                mapOf(
                    "name" to displayNameFor(uri),
                    "bytes" to bytes,
                )
            }
            callback.success(files.ifEmpty { null })
            return
        }

    }

    internal fun NativeActivityRuntime.pickProfileImage(result: MethodChannel.Result) {
        if (pendingImagePickResult != null) {
            result.success(null)
            return
        }
        pendingImagePickResult = result
        val intent = Intent().apply {
            if (android.os.Build.VERSION.SDK_INT >= 33) {
                action = android.provider.MediaStore.ACTION_PICK_IMAGES
                type = "image/*"
            } else {
                action = Intent.ACTION_PICK
                setDataAndType(android.provider.MediaStore.Images.Media.EXTERNAL_CONTENT_URI, "image/*")
            }
        }
        runCatching {
            activity.startActivityForResult(intent, pickProfileImageRequest)
        }.onFailure {
            pendingImagePickResult = null
            result.success(null)
        }
    }

    internal fun NativeActivityRuntime.pickUploadFile(result: MethodChannel.Result) {
        if (pendingFilePickResult != null) {
            result.success(null)
            return
        }
        pendingFilePickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf(
                    "text/*",
                    "application/octet-stream",
                    "application/pdf",
                    "application/json",
                    "application/xml",
                    "application/yaml",
                    "application/x-yaml",
                    "application/javascript",
                    "application/vnd.ms-excel",
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                    "application/vnd.openxmlformats-officedocument.presentationml.presentation",
                    "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                ),
            )
        }
        runCatching {
            activity.startActivityForResult(intent, pickUploadFileRequest)
        }.onFailure {
            pendingFilePickResult = null
            result.success(null)
        }
    }

    // W7：活动系统 · 阅读 — 从书库挑一本 PDF 上传。

    internal fun NativeActivityRuntime.pickPdfFile(result: MethodChannel.Result) {
        if (pendingPdfPickResult != null) {
            result.success(null)
            return
        }
        pendingPdfPickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/pdf"
        }
        runCatching {
            activity.startActivityForResult(intent, pickPdfFileRequest)
        }.onFailure {
            pendingPdfPickResult = null
            result.success(null)
        }
    }

    internal fun NativeActivityRuntime.pickUploadImages(result: MethodChannel.Result) {
        if (pendingImagesPickResult != null) {
            result.success(null)
            return
        }
        pendingImagesPickResult = result
        val intent = Intent().apply {
            if (android.os.Build.VERSION.SDK_INT >= 33) {
                action = android.provider.MediaStore.ACTION_PICK_IMAGES
                type = "image/*"
            } else {
                action = Intent.ACTION_PICK
                setDataAndType(android.provider.MediaStore.Images.Media.EXTERNAL_CONTENT_URI, "image/*")
            }
            if (android.os.Build.VERSION.SDK_INT >= 33) putExtra(android.provider.MediaStore.EXTRA_PICK_IMAGES_MAX, 10)
            else putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        }
        runCatching {
            activity.startActivityForResult(intent, pickUploadImagesRequest)
        }.onFailure {
            pendingImagesPickResult = null
            result.success(null)
        }
    }

    internal fun NativeActivityRuntime.displayNameFor(uri: Uri): String {
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (index >= 0 && cursor.moveToFirst()) {
                val value = cursor.getString(index)
                if (!value.isNullOrBlank()) return value
            }
        }
        return uri.lastPathSegment?.substringAfterLast('/')?.ifBlank { null } ?: "file"
    }
