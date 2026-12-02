import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_info.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/brand_logo.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/settings_controller.dart';
import '../bring/bring_settings_section.dart';
import 'backup_screen.dart';
import 'categories_section.dart';
import 'licenses.dart';

/// Einstellungen: Sprache, Design, Kochmodus, Warengruppen, Backup, Datenschutz,
/// bekannte Einschränkungen und Informationen zur App.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    ensureBundledLicensesRegistered();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        key: const PageStorageKey<String>('settings-list'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: <Widget>[
          _SettingsCard(
            icon: Icons.language,
            title: l10n.settingsSectionLanguage,
            child: const _LanguageSection(),
          ),
          _SettingsCard(
            icon: Icons.brightness_6_outlined,
            title: l10n.settingsSectionTheme,
            child: const _ThemeSection(),
          ),
          _SettingsCard(
            icon: Icons.soup_kitchen_outlined,
            title: l10n.settingsSectionCooking,
            child: const _CookingSection(),
          ),
          _SettingsCard(
            icon: Icons.category_outlined,
            title: l10n.settingsSectionCategories,
            child: const CategoriesSection(),
          ),
          _SettingsCard(
            icon: Icons.save_alt,
            title: l10n.settingsSectionData,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text(l10n.settingsBackupTile),
              subtitle: Text(l10n.settingsBackupTileHint),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
              ),
            ),
          ),
          _SettingsCard(
            icon: Icons.lock_outline,
            title: l10n.settingsSectionPrivacy,
            child: Column(
              children: <Widget>[
                _TextBlock(<String>[
                  l10n.settingsPrivacyOffline,
                  l10n.settingsPrivacyInternet,
                  l10n.settingsPrivacyScanner,
                  l10n.settingsPrivacyVoice,
                ]),
                const _WebConsentSwitch(),
                const _ProductConsentSwitch(),
                const _OnlineSearchConsentSwitch(),
              ],
            ),
          ),
          _SettingsCard(
            icon: Icons.shopping_bag_outlined,
            title: l10n.bringSettingsTitle,
            child: const BringSettingsSection(),
          ),
          _SettingsCard(
            icon: Icons.info_outline,
            title: l10n.settingsSectionLimits,
            child: _LimitsSection(<String>[
              l10n.settingsLimitTimer,
              l10n.settingsLimitOcr,
              l10n.settingsLimitProduct,
              l10n.settingsLimitBring,
              l10n.settingsLimitBackup,
            ]),
          ),
          _SettingsCard(
            icon: Icons.restaurant_menu,
            title: l10n.settingsSectionAbout,
            child: const _AboutSection(),
          ),
        ],
      ),
    );
  }
}

/// Karte mit Abschnittsüberschrift (Icon + Text) und beliebigem Inhalt.
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PanelCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Semantics(
              header: true,
              child: Row(
                children: <Widget>[
                  ExcludeSemantics(
                    child: Icon(
                      icon,
                      size: 22,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _LanguageSection extends StatelessWidget {
  const _LanguageSection();

  static const String _system = 'system';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = context.watch<SettingsController>();
    final selected = settings.languageCode ?? _system;
    String label(String code) => switch (code) {
      'de' => l10n.settingsLanguageGerman,
      'en' => l10n.settingsLanguageEnglish,
      _ => code,
    };
    final options = <String>[_system, ...SettingsController.supportedLanguages];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final code in options)
                ChoiceChip(
                  label: Text(
                    code == _system ? l10n.settingsLanguageSystem : label(code),
                  ),
                  avatar: code == _system
                      ? const Icon(Icons.smartphone, size: 18)
                      : null,
                  selected: selected == code,
                  showCheckmark: true,
                  onSelected: (_) =>
                      settings.setLanguage(code == _system ? null : code),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.settingsLanguageHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeSection extends StatelessWidget {
  const _ThemeSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = context.watch<SettingsController>();
    final options = <(ThemeMode, String, IconData)>[
      (ThemeMode.system, l10n.settingsThemeSystem, Icons.brightness_auto),
      (ThemeMode.light, l10n.settingsThemeLight, Icons.light_mode_outlined),
      (ThemeMode.dark, l10n.settingsThemeDark, Icons.dark_mode_outlined),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final (mode, label, icon) in options)
            ChoiceChip(
              label: Text(label),
              avatar: Icon(icon, size: 18),
              selected: settings.themeMode == mode,
              showCheckmark: true,
              onSelected: (_) => settings.setThemeMode(mode),
            ),
        ],
      ),
    );
  }
}

class _CookingSection extends StatelessWidget {
  const _CookingSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = context.watch<SettingsController>();
    return Column(
      children: <Widget>[
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          secondary: const Icon(Icons.notifications_active_outlined),
          title: Text(l10n.settingsVisualAlert),
          subtitle: Text(l10n.settingsVisualAlertHint),
          value: settings.visualAlertEnabled,
          onChanged: settings.setVisualAlertEnabled,
        ),
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          secondary: const Icon(Icons.animation),
          title: Text(l10n.settingsReduceMotion),
          subtitle: Text(l10n.settingsReduceMotionHint),
          value: settings.reduceMotion,
          onChanged: settings.setReduceMotion,
        ),
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          secondary: const Icon(Icons.vibration),
          title: Text(l10n.settingsHaptics),
          subtitle: Text(l10n.settingsHapticsHint),
          value: settings.hapticsEnabled,
          onChanged: settings.setHapticsEnabled,
        ),
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          secondary: const Icon(Icons.screen_lock_portrait_outlined),
          title: Text(l10n.settingsKeepScreenOn),
          subtitle: Text(l10n.settingsKeepScreenOnHint),
          value: settings.keepScreenOn,
          onChanged: settings.setKeepScreenOn,
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

/// Dauerhafte Zustimmung zum Laden einer Webseite beim Weblink-Import
/// (sonst fragt der Import vor jedem Abruf).
class _WebConsentSwitch extends StatelessWidget {
  const _WebConsentSwitch();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = context.watch<SettingsController>();
    return SwitchListTile(
      key: const ValueKey<String>('settings-web-consent'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      secondary: const Icon(Icons.public),
      title: Text(l10n.settingsWebConsent),
      subtitle: Text(l10n.settingsWebConsentHint),
      value: settings.webImportConsent,
      onChanged: settings.setWebImportConsent,
    );
  }
}

/// Dauerhafte Zustimmung zum Nachschlagen eines Strichcodes bei Open Food Facts
/// (sonst fragt der Produkt-Import bei jeder Suche).
class _ProductConsentSwitch extends StatelessWidget {
  const _ProductConsentSwitch();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = context.watch<SettingsController>();
    return SwitchListTile(
      key: const ValueKey<String>('settings-product-consent'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      secondary: const Icon(Icons.qr_code_scanner),
      title: Text(l10n.settingsProductConsent),
      subtitle: Text(l10n.settingsProductConsentHint),
      value: settings.productLookupConsent,
      onChanged: settings.setProductLookupConsent,
    );
  }
}

/// Dauerhafte Zustimmung zur Online-Suche nach Produkten und Fotos (sonst
/// fragt die Suche beim ersten Mal je Bildschirm).
class _OnlineSearchConsentSwitch extends StatelessWidget {
  const _OnlineSearchConsentSwitch();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = context.watch<SettingsController>();
    return SwitchListTile(
      key: const ValueKey<String>('settings-online-consent'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      secondary: const Icon(Icons.travel_explore),
      title: Text(l10n.settingsOnlineConsent),
      subtitle: Text(l10n.settingsOnlineConsentHint),
      value: settings.onlineSearchConsent,
      onChanged: settings.setOnlineSearchConsent,
    );
  }
}

class _TextBlock extends StatelessWidget {
  const _TextBlock(this.paragraphs);

  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < paragraphs.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            Text(
              paragraphs[i],
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

class _LimitsSection extends StatelessWidget {
  const _LimitsSection(this.items);

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: ExcludeSemantics(
                    child: Icon(
                      Icons.arrow_right,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    items[i],
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const BrandLogo(size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.appName, style: theme.textTheme.titleLarge),
                    Text(
                      l10n.settingsAboutVersion(AppInfo.versionLabel),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.settingsAboutTagline,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: const Icon(Icons.description_outlined),
          title: Text(l10n.settingsLicenses),
          subtitle: Text(l10n.settingsLicensesHint),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            ensureBundledLicensesRegistered();
            showLicensePage(
              context: context,
              applicationName: l10n.appName,
              applicationVersion: AppInfo.versionLabel,
              applicationIcon: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: BrandLogo(size: 64),
              ),
            );
          },
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}
