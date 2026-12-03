package com.presencekit.mobile

/** Existing installations store this Android component name in accessibility settings. */
@Deprecated("Compatibility component; implementation lives in CompanionAccessibilityService")
class YexuanAccessibilityService : CompanionAccessibilityService()

internal val accessibilityComponentClass = YexuanAccessibilityService::class.java
