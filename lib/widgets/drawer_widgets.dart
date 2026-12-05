import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../controllers/personalization_controller.dart';
import '../l10n/l10n.dart';
import '../models/app_models.dart';
import 'common_widgets.dart';
import 'personalization_widgets.dart';

/// Wujian layered drawer (Phase 0.3): paper2 base, deep-plum gradient
/// profile card, two grouped cards, quiet connection footer.
/// Replaces the old flat 7-item route list entirely.
class YxDrawer extends StatelessWidget {
  const YxDrawer({
    super.key,
    this.personalization,
    required this.c,
    required this.connected,
    required this.onRoute,
    required this.onOpenSettings,
    required this.onOpenAppearance,
    required this.onOpenProfileEditor,
  });

  final PersonalizationController? personalization;
  final YxPalette c;
  final bool connected;
  final ValueChanged<AppRoute> onRoute;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenAppearance;
  final VoidCallback onOpenProfileEditor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = personalization?.name.trim() ?? '';
    final displayName = name.isEmpty ? 'P' : name;
    return Drawer(
      width: MediaQuery.sizeOf(context).width * 0.84,
      backgroundColor: c.surfaceSoft,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProfileCard(
                      c: c,
                      displayName: displayName,
                      avatarBytes: personalization?.avatar,
                      hint: l10n.drawerEditProfileHint,
                      onTap: onOpenProfileEditor,
                    ),
                    const SizedBox(height: 14),
                    _GroupLabel(c: c, label: l10n.drawerImmersiveSection),
                    _GroupCard(
                      c: c,
                      children: [
                        _DrawerEntry(
                          c: c,
                          icon: Icons.nightlight_outlined,
                          title: l10n.drawerDreamEntry,
                          subtitle: l10n.drawerDreamEntrySubtitle,
                          onTap: () => onRoute(AppRoute.dream),
                        ),
                        _DrawerEntry(
                          c: c,
                          icon: Icons.extension_outlined,
                          title: l10n.drawerTogetherEntry,
                          subtitle: l10n.drawerTogetherEntrySubtitle,
                          onTap: () => onRoute(AppRoute.activity),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _GroupLabel(c: c, label: l10n.drawerThemeSection),
                    _GroupCard(
                      c: c,
                      children: [
                        _DrawerEntry(
                          c: c,
                          icon: Icons.menu_book_outlined,
                          title: l10n.drawerAppearanceEntry,
                          subtitle: l10n.drawerAppearanceEntrySubtitle,
                          onTap: onOpenAppearance,
                        ),
                        _DrawerEntry(
                          c: c,
                          icon: Icons.settings_outlined,
                          title: l10n.drawerConnectionEntry,
                          subtitle: l10n.drawerConnectionEntrySubtitle,
                          onTap: onOpenSettings,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _DrawerVersion(c: c),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceDeep,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.surfaceEdge),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: connected ? c.ok : c.ink3,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${connected ? l10n.topBarPresent : l10n.topBarAway} · ${l10n.drawerConnectionHint}',
                        style: mono(c, 9.5, color: c.ink2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.c,
    required this.displayName,
    required this.avatarBytes,
    required this.hint,
    required this.onTap,
  });

  final YxPalette c;
  final String displayName;
  final Uint8List? avatarBytes;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final firstChar = displayName.characters.first;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.characterDeep, c.character],
            ),
            boxShadow: [
              BoxShadow(
                color: c.characterDeep.withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.characterSoft,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: c.characterOn.withValues(alpha: 0.4),
                  ),
                  image: avatarBytes == null
                      ? null
                      : DecorationImage(
                          image: MemoryImage(avatarBytes!),
                          fit: BoxFit.cover,
                        ),
                ),
                child: avatarBytes == null
                    ? Center(
                        child: Text(
                          firstChar,
                          style: serif(
                            c,
                            19,
                            color: c.character,
                            weight: FontWeight.w600,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: serif(
                        c,
                        17,
                        color: c.characterOn,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      style: mono(
                        c,
                        9.5,
                        color: c.characterOn.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.c, required this.label});

  final YxPalette c;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
    child: Text(label, style: mono(c, 10, color: c.ink3, spacing: 1)),
  );
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.c, required this.children});

  final YxPalette c;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: c.surfaceEdge),
    ),
    child: Column(children: children),
  );
}

class _DrawerEntry extends StatelessWidget {
  const _DrawerEntry({
    required this.c,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final YxPalette c;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: c.characterSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: c.character),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: serif(c, 15, color: c.ink1, weight: FontWeight.w500),
                  ),
                  Text(subtitle, style: mono(c, 9.5, color: c.ink3)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.ink3),
          ],
        ),
      ),
    );
  }
}

class _DrawerVersion extends StatelessWidget {
  const _DrawerVersion({required this.c});

  final YxPalette c;

  @override
  Widget build(BuildContext context) => FutureBuilder<PackageInfo>(
    future: PackageInfo.fromPlatform(),
    builder: (context, snapshot) {
      final packageInfo = snapshot.data;
      if (packageInfo == null) return const SizedBox.shrink();
      final buildNumber = packageInfo.buildNumber;
      final version = buildNumber.isEmpty
          ? packageInfo.version
          : '${packageInfo.version}+$buildNumber';
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          context.l10n.drawerVersionLabel(version),
          style: mono(c, 9, color: c.ink3),
        ),
      );
    },
  );
}
