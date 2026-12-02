import 'package:flutter/material.dart';

import '../../core/app_info.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/brand_logo.dart';
import '../../shared/widgets/panel_card.dart';
import '../household/household_screen.dart';
import '../import/import_hub_screen.dart';
import '../settings/backup_screen.dart';
import '../settings/settings_screen.dart';
import '../shopping/pantry_screen.dart';
import '../sync/sync_screen.dart';

/// Menü "Mehr": Haushalt, Vorrat, Import, Einstellungen, Backup, Über die App.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreTitle)),
      body: GridBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            _MoreTile(
              key: const ValueKey<String>('more-household'),
              icon: Icons.groups_outlined,
              title: l10n.moreHousehold,
              subtitle: l10n.moreHouseholdSubtitle,
              builder: (_) => const HouseholdScreen(),
            ),
            _MoreTile(
              key: const ValueKey<String>('more-pantry'),
              icon: Icons.kitchen_outlined,
              title: l10n.morePantry,
              subtitle: l10n.morePantrySubtitle,
              builder: (_) => const PantryScreen(),
            ),
            _MoreTile(
              key: const ValueKey<String>('more-import'),
              icon: Icons.file_download_outlined,
              title: l10n.moreImport,
              subtitle: l10n.moreImportSubtitle,
              builder: (_) => const ImportHubScreen(),
            ),
            _MoreTile(
              key: const ValueKey<String>('more-sync'),
              icon: Icons.sync,
              title: l10n.syncTitle,
              subtitle: l10n.syncSubtitle,
              builder: (_) => const SyncScreen(),
            ),
            _MoreTile(
              key: const ValueKey<String>('more-backup'),
              icon: Icons.backup_outlined,
              title: l10n.moreBackup,
              subtitle: l10n.moreBackupSubtitle,
              builder: (_) => const BackupScreen(),
            ),
            _MoreTile(
              key: const ValueKey<String>('more-settings'),
              icon: Icons.settings_outlined,
              title: l10n.moreSettings,
              subtitle: l10n.moreSettingsSubtitle,
              builder: (_) => const SettingsScreen(),
            ),
            PanelCard(
              key: const ValueKey<String>('more-about'),
              margin: const EdgeInsets.only(bottom: 10),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: AppInfo.name,
                applicationVersion: AppInfo.versionLabel,
                applicationIcon: const BrandLogo(size: 56),
                applicationLegalese: l10n.moreAboutLegalese,
              ),
              child: _TileContent(
                icon: Icons.info_outline,
                title: l10n.moreAbout,
                subtitle: '${l10n.moreAboutSubtitle} · ${AppInfo.versionLabel}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.builder,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute<void>(builder: builder)),
      child: _TileContent(
        icon: icon,
        title: title,
        subtitle: subtitle,
        chevron: true,
      ),
    );
  }
}

class _TileContent extends StatelessWidget {
  const _TileContent({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.chevron = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 28, color: theme.colorScheme.secondary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleMedium),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (chevron) const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
