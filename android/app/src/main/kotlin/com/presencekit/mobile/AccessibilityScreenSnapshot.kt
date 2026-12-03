package com.presencekit.mobile

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.graphics.Bitmap
import android.graphics.Path
import android.graphics.Rect
import android.hardware.HardwareBuffer
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Base64
import android.util.DisplayMetrics
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import java.io.ByteArrayOutputStream
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.Executor



    internal fun CompanionAccessibilityService.requestScreenContextCapture(
        allowDebugCapture: Boolean,
        callback: (Map<String, Any?>?) -> Unit,
    ) {
        if (!allowDebugCapture && !screenContextUploadEnabled()) {
            callback(null)
            return
        }
        handler.post {
            if (!allowDebugCapture && !screenContextUploadEnabled()) {
                callback(null)
                return@post
            }
            callback(captureScreenContextOnHandler())
        }
    }

    internal fun CompanionAccessibilityService.captureScreenContextOnHandler(): Map<String, Any?>? {
        val now = SystemClock.uptimeMillis()
        val root = rootInActiveWindow
        val packageName = root?.packageName?.toString()
            ?: dirtyPackageName
        val appLabel = appLabel(packageName)
        val cached = CompanionAccessibilityService.lastSnapshot
        if (cached != null &&
            cached["packageName"] == packageName &&
            (!snapshotDirty || now - lastSnapshotAt < CompanionAccessibilityService.SNAPSHOT_MIN_INTERVAL_MS)
        ) {
            return cached
        }

        sensitiveAppReason(packageName, appLabel)?.let { reason ->
            return storeSnapshot(blockedSnapshot(reason), now)
        }
        if (root != null && containsPasswordNode(root, 0)) {
            return storeSnapshot(
                blockedSnapshot("\u68c0\u6d4b\u5230\u5bc6\u7801\u8f93\u5165\u6846"),
                now,
            )
        }
        val className = root?.className?.toString().orEmpty()
        val windowTitle = root?.window?.title
            ?.toString()
            ?.trim()
            ?.take(120)
            .orEmpty()
        val visible = linkedSetOf<String>()
        val clickable = linkedSetOf<String>()
        if (root != null) {
            collectNodeText(root, visible, clickable, 0)
        }
        if (containsSensitiveKeyword(listOf(windowTitle) + visible + clickable)) {
            return storeSnapshot(
                blockedSnapshot("\u68c0\u6d4b\u5230\u654f\u611f\u5173\u952e\u8bcd"),
                now,
            )
        }
        return storeSnapshot(
            mapOf(
                "isBlocked" to false,
                "blockedReason" to "",
                "textUploadAllowed" to true,
                "packageName" to packageName,
                "appLabel" to appLabel,
                "className" to className,
                "windowTitle" to windowTitle,
                "visibleText" to visible.take(60),
                "clickableText" to clickable.take(40),
                "capturedAt" to (System.currentTimeMillis() / 1000.0),
            ),
            now,
        )
    }

    internal fun CompanionAccessibilityService.storeSnapshot(
        snapshot: Map<String, Any?>,
        capturedAt: Long,
    ): Map<String, Any?> {
        CompanionAccessibilityService.lastSnapshot = snapshot
        lastSnapshotAt = capturedAt
        snapshotDirty = false
        dirtyPackageName = ""
        return snapshot
    }

    internal fun CompanionAccessibilityService.screenContextUploadEnabled(): Boolean {
        val prefs = getSharedPreferences(BackendSecurityPolicy.PREFS_NAME, android.content.Context.MODE_PRIVATE)
        return BackendSecurityPolicy.screenContextUploadEnabled(prefs)
    }

    internal fun CompanionAccessibilityService.blockedSnapshot(reason: String): Map<String, Any?> {
        return mapOf(
            "isBlocked" to true,
            "blockedReason" to reason,
            "textUploadAllowed" to false,
            "packageName" to "",
            "appLabel" to "",
            "className" to "",
            "windowTitle" to "",
            "visibleText" to emptyList<String>(),
            "clickableText" to emptyList<String>(),
            "capturedAt" to (System.currentTimeMillis() / 1000.0),
        )
    }

    internal fun CompanionAccessibilityService.containsPasswordNode(node: AccessibilityNodeInfo, depth: Int): Boolean {
        if (depth > 12) return false
        if (node.isPassword) return true
        for (index in 0 until node.childCount) {
            val child = node.getChild(index) ?: continue
            if (containsPasswordNode(child, depth + 1)) return true
        }
        return false
    }

    internal fun CompanionAccessibilityService.sensitiveAppReason(packageName: String, appLabel: String): String? {
        val packageLower = packageName.lowercase()
        if (CompanionAccessibilityService.sensitivePackageHints.any(packageLower::contains)) {
            return "\u654f\u611f\u5e94\u7528\u5df2\u8fc7\u6ee4"
        }
        if (CompanionAccessibilityService.sensitiveAppLabelHints.any(appLabel::contains)) {
            return "\u654f\u611f\u5e94\u7528\u5df2\u8fc7\u6ee4"
        }
        return null
    }

    internal fun CompanionAccessibilityService.containsSensitiveKeyword(values: Iterable<String>): Boolean {
        return values.any { value -> CompanionAccessibilityService.sensitiveTextHints.any(value::contains) }
    }

    internal fun CompanionAccessibilityService.collectNodeText(
        node: AccessibilityNodeInfo,
        visible: LinkedHashSet<String>,
        clickable: LinkedHashSet<String>,
        depth: Int,
    ) {
        if (depth > 8 || visible.size >= 80) return
        if (!node.isVisibleToUser) return
        val text = node.text?.toString()?.trim().orEmpty()
        val description = node.contentDescription?.toString()?.trim().orEmpty()
        val label = when {
            text.isNotBlank() -> text
            description.isNotBlank() -> description
            else -> ""
        }.replace(Regex("\\s+"), " ").take(80)
        if (label.isNotBlank()) {
            visible.add(label)
            if (node.isClickable || node.isFocusable) {
                clickable.add(label)
            }
        }
        for (index in 0 until node.childCount) {
            val child = node.getChild(index) ?: continue
            collectNodeText(child, visible, clickable, depth + 1)
        }
    }

    internal fun CompanionAccessibilityService.appLabel(packageName: String): String {
        if (packageName.isBlank()) return ""
        return runCatching {
            val info = packageManager.getApplicationInfo(packageName, 0)
            packageManager.getApplicationLabel(info).toString()
        }.getOrDefault("")
    }
