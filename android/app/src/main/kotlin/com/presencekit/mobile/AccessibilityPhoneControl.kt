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



    internal fun CompanionAccessibilityService.capturePhoneControlObservationOnHandler(
        callback: (CompanionAccessibilityService.PhoneControlObservation?) -> Unit,
    ) {
        val root = rootInActiveWindow
        if (root == null) {
            callback(null)
            return
        }
        val packageName = root.packageName?.toString().orEmpty()
        val screenTitle = root.window?.title?.toString()?.trim()?.take(120).orEmpty()
        val nodes = mutableListOf<CompanionAccessibilityService.PhoneControlNode>()
        collectActionableNodes(root, nodes, 0)
        val metrics = resources.displayMetrics
        captureScreenshotBase64 { screenshot ->
            callback(
                CompanionAccessibilityService.PhoneControlObservation(
                    packageName = packageName,
                    screenTitle = screenTitle,
                    nodes = nodes,
                    screenWidth = metrics.widthPixels,
                    screenHeight = metrics.heightPixels,
                    screenshotBase64 = screenshot,
                ),
            )
        }
    }

    internal fun CompanionAccessibilityService.collectActionableNodes(
        node: AccessibilityNodeInfo,
        out: MutableList<CompanionAccessibilityService.PhoneControlNode>,
        depth: Int,
    ) {
        if (depth > 14 || out.size >= 120) return
        if (node.isVisibleToUser) {
            val text = node.text?.toString()?.trim().orEmpty()
            val description = node.contentDescription?.toString()?.trim().orEmpty()
            val actionable = node.isClickable || node.isEditable || node.isScrollable || node.isFocusable
            if (actionable && (text.isNotBlank() || description.isNotBlank())) {
                val bounds = Rect()
                node.getBoundsInScreen(bounds)
                if (!bounds.isEmpty) {
                    out.add(
                        CompanionAccessibilityService.PhoneControlNode(
                            id = "n${out.size}",
                            text = text.take(60),
                            contentDesc = description.take(60),
                            clickable = node.isClickable,
                            bounds = Rect(bounds),
                        ),
                    )
                }
            }
        }
        for (index in 0 until node.childCount) {
            val child = node.getChild(index) ?: continue
            collectActionableNodes(child, out, depth + 1)
        }
    }

    internal fun CompanionAccessibilityService.captureObservation(current: () -> Boolean, callback: (String?) -> Unit) {
        handler.post {
            if (!current() || !ScreenObservationClient.available(this) || CompanionAccessibilityService.activeService !== this) {
                callback(null); return@post
            }
            val root = rootInActiveWindow
            if (root == null || containsPasswordNode(root, 0)) { callback(null); return@post }
            val pkg = root.packageName?.toString().orEmpty()
            val visible = linkedSetOf<String>()
            val clickable = linkedSetOf<String>()
            collectNodeText(root, visible, clickable, 0)
            if (sensitiveAppReason(pkg, appLabel(pkg)) != null || containsSensitiveKeyword(visible + clickable)) {
                callback(null); return@post
            }
            captureScreenshotBase64(resize = true) { image ->
                callback(if (current() && ScreenObservationClient.available(this) && CompanionAccessibilityService.activeService === this) image else null)
            }
        }
    }

    internal fun CompanionAccessibilityService.captureScreenshotBase64(resize: Boolean = false, callback: (String?) -> Unit) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            callback(null)
            return
        }
        val executor = Executor { command -> handler.post(command) }
        val dispatched = runCatching {
            takeScreenshotForControl(
                android.view.Display.DEFAULT_DISPLAY,
                executor,
                object : AccessibilityService.TakeScreenshotCallback {
                    override fun onSuccess(result: AccessibilityService.ScreenshotResult) {
                        val bitmap = runCatching {
                            Bitmap.wrapHardwareBuffer(result.hardwareBuffer, result.colorSpace)
                        }.getOrNull()
                        result.hardwareBuffer.close()
                        val encoded = bitmap?.let { hwBitmap ->
                            runCatching {
                                val software = hwBitmap.copy(Bitmap.Config.ARGB_8888, false)
                                try {
                                    val ratio = if (resize) (1280.0 / maxOf(software.width, software.height)).coerceAtMost(1.0) else 1.0
                                    val scaled = Bitmap.createScaledBitmap(software,
                                        (software.width*ratio).toInt().coerceAtLeast(1), (software.height*ratio).toInt().coerceAtLeast(1), true)
                                    try {
                                        val stream = ByteArrayOutputStream()
                                        scaled.compress(Bitmap.CompressFormat.JPEG, 70, stream)
                                        Base64.encodeToString(stream.toByteArray(), Base64.NO_WRAP)
                                    } finally { if (scaled !== software) scaled.recycle() }
                                } finally { software.recycle(); hwBitmap.recycle() }
                            }.getOrNull()
                        }
                        callback(encoded)
                    }

                    override fun onFailure(errorCode: Int) {
                        callback(null)
                    }
                },
            )
            true
        }.getOrDefault(false)
        if (!dispatched) callback(null)
    }

    internal fun CompanionAccessibilityService.performTapOnHandler(xRatio: Float, yRatio: Float, callback: (Boolean) -> Unit) {
        val metrics = resources.displayMetrics
        val x = (xRatio.coerceIn(0f, 1f) * metrics.widthPixels)
        val y = (yRatio.coerceIn(0f, 1f) * metrics.heightPixels)
        val path = Path().apply { moveTo(x, y) }
        val stroke = GestureDescription.StrokeDescription(path, 0, 80)
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        val dispatched = dispatchGesture(
            gesture,
            object : AccessibilityService.GestureResultCallback() {
                override fun onCompleted(gestureDescription: GestureDescription?) {
                    callback(true)
                }

                override fun onCancelled(gestureDescription: GestureDescription?) {
                    callback(false)
                }
            },
            handler,
        )
        if (!dispatched) callback(false)
    }

    internal fun CompanionAccessibilityService.performTypeOnHandler(xRatio: Float, yRatio: Float, text: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val metrics = resources.displayMetrics
        val x = (xRatio.coerceIn(0f, 1f) * metrics.widthPixels).toInt()
        val y = (yRatio.coerceIn(0f, 1f) * metrics.heightPixels).toInt()
        val target = findEditableNodeAtPoint(root, x, y) ?: return false
        val arguments = Bundle().apply {
            putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, text)
        }
        target.performAction(AccessibilityNodeInfo.ACTION_FOCUS)
        return target.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, arguments)
    }

    internal fun CompanionAccessibilityService.findEditableNodeAtPoint(
        node: AccessibilityNodeInfo,
        x: Int,
        y: Int,
    ): AccessibilityNodeInfo? {
        val bounds = Rect()
        node.getBoundsInScreen(bounds)
        if (!bounds.contains(x, y)) return null
        for (index in 0 until node.childCount) {
            val child = node.getChild(index) ?: continue
            findEditableNodeAtPoint(child, x, y)?.let { return it }
        }
        return if (node.isEditable) node else null
    }

    internal fun CompanionAccessibilityService.performScrollOnHandler(direction: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val target = findScrollableNode(root, 0) ?: return false
        val action = if (direction == "up" || direction == "left") {
            AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD
        } else {
            AccessibilityNodeInfo.ACTION_SCROLL_FORWARD
        }
        return target.performAction(action)
    }

    internal fun CompanionAccessibilityService.findScrollableNode(node: AccessibilityNodeInfo, depth: Int): AccessibilityNodeInfo? {
        if (depth > 14) return null
        if (node.isScrollable) return node
        for (index in 0 until node.childCount) {
            val child = node.getChild(index) ?: continue
            findScrollableNode(child, depth + 1)?.let { return it }
        }
        return null
    }
