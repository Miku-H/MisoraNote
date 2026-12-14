import 'package:flutter/material.dart';
import 'package:misora_note/constants.dart';
import 'package:misora_note/core/network/proxy.dart';
import 'package:misora_note/core/utils/util.dart';
import 'package:misora_note/features/component/custom_dialog.dart';
import 'package:misora_note/features/component/drop_drown.dart';
import 'package:misora_note/features/component/proxy_settings_dialog.dart';
import 'package:misora_note/features/component/update/app_check_update.dart';
import 'package:misora_note/features/component/update/database_update.dart';
import 'package:misora_note/features/component/image.dart';
import 'package:misora_note/features/component/tag.dart';
import 'package:misora_note/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import "package:misora_note/core/di/di.dart";

class DropDownSettings<T> extends StatelessWidget {
  final List<(T?, String)> items;
  final String title;
  final T? currentValue;
  final Future<void> Function(T) onSelected;

  const DropDownSettings({
    super.key,
    required this.title,
    required this.items,
    required this.onSelected,
    required this.currentValue,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final mediaWidth = MediaQuery.of(context).size.width;

    return ListTile(
      title: Text(title, style: textTheme.titleMedium),
      trailing: SizedBox(
        width: mediaWidth < 600 ? 150 : mediaWidth / 6,
        child: DropdownWithRadio<T>(
          showLeadingDot: false,
          label: title,
          value: currentValue,
          items: items,
          onChanged: (value) async {
            if (value != null) {
              await onSelected(value);
            }
          },
        ),
      ),
    );
  }
}

class SwitchSettings extends StatelessWidget {
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  const SwitchSettings({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListTile(
      title: Text(title, style: textTheme.titleMedium),
      trailing: Switch(value: value, onChanged: onChanged),
    );
  }
}

class CheckSettings extends StatelessWidget {
  final String title;
  final Widget child;

  const CheckSettings({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListTile(
      title: Text(title, style: textTheme.titleMedium),
      trailing: child,
    );
  }
}

class SubSettingsPage extends ConsumerStatefulWidget {
  final String title;
  final List<Widget> children;
  const SubSettingsPage({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _SubSettingsPageState();
}

class _SubSettingsPageState extends ConsumerState<SubSettingsPage> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 32, vertical: 0),
          child: Text(
            widget.title,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.primary,
            ),
          ),
        ),
        BaseCard(
          border: Border.all(color: colors.outlineVariant),
          child: Column(
            children: widget.children.map((child) {
              return Column(
                children: [
                  SizedBox(height: 8),
                  child,
                  child != widget.children.last
                      ? Divider(
                          height: 1,
                          thickness: 0.5,
                          color: colors.outlineVariant,
                          indent: 16,
                        )
                      : SizedBox(height: 8),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class ThemeColorSettings extends ConsumerWidget {
  final int colorValue;

  const ThemeColorSettings({super.key, required this.colorValue});

  static const _presetColors = <int>[
    0xFF4F6BED,
    0xFF6750A4,
    0xFF006C67,
    0xFF2E7D32,
    0xFFC2416C,
    0xFFB85C00,
    0xFF4B607F,
    0xFF7D5260,
  ];

  String _hex(int value) =>
      '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  Future<void> _pickColor(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<int>(
      context: context,
      builder: (context) => _ThemeColorDialog(
        initialColor: colorValue,
        presetColors: _presetColors,
      ),
    );
    if (result != null) {
      await ref.read(themeSeedColorProvider.notifier).set(result);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    return ListTile(
      title: Text(t.theme_color),
      subtitle: Text(_hex(colorValue)),
      trailing: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Color(colorValue),
          shape: BoxShape.circle,
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
      ),
      onTap: () => _pickColor(context, ref),
    );
  }
}

class _ThemeColorDialog extends StatefulWidget {
  final int initialColor;
  final List<int> presetColors;

  const _ThemeColorDialog({
    required this.initialColor,
    required this.presetColors,
  });

  @override
  State<_ThemeColorDialog> createState() => _ThemeColorDialogState();
}

class _ThemeColorDialogState extends State<_ThemeColorDialog> {
  late int _selected;
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialColor;
    _controller = TextEditingController(text: _hex(widget.initialColor));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _hex(int value) =>
      '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  void _selectPreset(int value) {
    setState(() {
      _selected = value;
      _controller.text = _hex(value);
      _error = null;
    });
  }

  void _apply() {
    final t = AppLocalizations.of(context)!;
    final hex = _controller.text.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) {
      setState(() => _error = t.invalid_color);
      return;
    }
    Navigator.pop(context, int.parse('FF$hex', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(t.custom_theme_color),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final value in widget.presetColors)
                  Semantics(
                    button: true,
                    label: _hex(value),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _selectPreset(value),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(value),
                          border: Border.all(
                            width: _selected == value ? 3 : 1,
                            color: _selected == value
                                ? colors.onSurface
                                : colors.outline,
                          ),
                        ),
                        child: _selected == value
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              onSubmitted: (_) => _apply(),
              decoration: InputDecoration(
                labelText: t.theme_color,
                hintText: t.hex_color_hint,
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(onPressed: _apply, child: Text(t.apply)),
      ],
    );
  }
}

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final packageInfo = ref.watch(packageInfoProvider);
    final appAutoUpdate = ref.watch(appAutoUpdateProvider);
    final language = ref.watch(languageProvider);
    final area = ref.watch(databaseAreaProvider);
    final dbVersion = ref.watch(currentDbVersionProvider);
    final autoUpdate = ref.watch(databaseAutoUpdateProvider);
    final useOldVersion = ref.watch(useOldVersionProvider);
    final themeMode = ref.watch(themeModeProvider);
    final themeSeedColor = ref.watch(themeSeedColorProvider);
    final proxyConfig = ref.watch(proxyConfigProvider);
    if (packageInfo.isLoading ||
        language.isLoading ||
        area.isLoading ||
        dbVersion.isLoading ||
        autoUpdate.isLoading ||
        useOldVersion.isLoading ||
        themeMode.isLoading ||
        themeSeedColor.isLoading ||
        appAutoUpdate.isLoading ||
        proxyConfig.isLoading) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final info = packageInfo.value;
    final version = info == null
        ? t.unknown
        : '${info.version}${info.buildNumber.isEmpty ? '' : ' (${info.buildNumber})'}';

    return Scaffold(
      body: ListView(
        children: [
          // 应用信息区域
          Container(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Text(
                  '${t.app_name} v$version',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                SizedBox(height: 12),
                LocalImage(path: '${FilePath.img}/icon.png'),
              ],
            ),
          ),

          SizedBox(height: 16),

          SubSettingsPage(
            title: t.appearance_settings,
            children: [
              DropDownSettings<ThemeMode>(
                title: t.theme_mode,
                items: [
                  (ThemeMode.system, t.theme_system),
                  (ThemeMode.light, t.theme_light),
                  (ThemeMode.dark, t.theme_dark),
                ],
                onSelected: (value) async {
                  await ref.read(themeModeProvider.notifier).set(value);
                },
                currentValue: themeMode.value,
              ),
              ThemeColorSettings(colorValue: themeSeedColor.value!),
            ],
          ),

          SizedBox(height: 16),

          SubSettingsPage(
            title: t.app_settings,
            children: [
              DropDownSettings<Language>(
                title: t.language,
                items: Language.values
                    .map((lang) => (lang, lang.name))
                    .toList(),
                onSelected: (value) async {
                  await ref.read(languageProvider.notifier).set(value);
                },
                currentValue: language.value,
              ),
              CheckSettings(
                title: "${t.version}: $version",
                child: IconButton(
                  onPressed: () async {
                    // 显示加载提示
                    final newer = await LoadingDialog.show(
                      context,
                      title: t.checking_update,
                      task: fetchLatestRelease(),
                    );
                    if (!context.mounted) return;
                    if (newer == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(t.checking_update_failed)),
                      );
                      return;
                    }
                    final service = GithubUpdateService(newer: newer);
                    await showDialog<Widget>(
                      context: context,
                      builder: (BuildContext context) {
                        return service.checkUpdate(packageInfo.value?.version)
                            ? service
                            : const GithubUpdateService(newer: null);
                      },
                    );
                  },
                  icon: Icon(Icons.update),
                ),
              ),
              SwitchSettings(
                title: t.app_check_auto_update,
                value: appAutoUpdate.value!,
                onChanged: (bool newValue) {
                  ref.read(appAutoUpdateProvider.notifier).set(newValue);
                },
              ),
            ],
          ),

          SizedBox(height: 16),

          SubSettingsPage(
            title: t.network_settings,
            children: [
              ListTile(
                title: Text(
                  t.proxy,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                subtitle: Text(
                  proxyConfig.value?.enabled == true
                      ? '${t.proxy_enabled}: ${proxyConfig.value!.address}'
                      : t.proxy_disabled,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final result = await showDialog<ProxyConfig>(
                    context: context,
                    builder: (context) => ProxySettingsDialog(
                      initial: proxyConfig.value ?? const ProxyConfig(),
                    ),
                  );
                  if (result == null) return;
                  await ref.read(proxyConfigProvider.notifier).set(result);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t.proxy_saved)),
                  );
                },
              ),
            ],
          ),

          SizedBox(height: 16),

          SubSettingsPage(
            title: t.database_settings,
            children: [
              DropDownSettings<Area>(
                title: t.database_area,
                items: [
                  (Area.cn, t.cn_server),
                  (Area.tw, t.tw_server),
                  (Area.jp, t.jp_server),
                ],
                onSelected: (value) async {
                  ref.read(databaseAreaProvider.notifier).set(value);
                },
                currentValue: area.value,
              ),
              CheckSettings(
                title: "${t.database_last_update} ${dbVersion.value ?? ''}",
                child: IconButton(
                  onPressed: () async {
                    final latestVersion = await LoadingDialog.show(
                      context,
                      title: t.checking_update,
                      task: checkDatabaseUpdate(area.value!),
                    );
                    if (!context.mounted) return;
                    if (latestVersion == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(t.checking_update_failed)),
                      );
                      return;
                    }
                    await showDialog<Widget>(
                      context: context,
                      builder: (BuildContext context) {
                        return DatabaseUpdateService(newVersion: latestVersion);
                      },
                    );
                  },

                  icon: Icon(Icons.refresh),
                ),
              ),
              CheckSettings(
                title: t.force_update,
                child: IconButton(
                  onPressed: () async {
                    final latestVersion = await LoadingDialog.show(
                      context,
                      title: t.checking_update,
                      task: checkDatabaseUpdate(area.value!),
                    );
                    if (!context.mounted) return;
                    if (latestVersion == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(t.checking_update_failed)),
                      );
                      return;
                    }
                    await updateDatabase(ref, context, latestVersion);
                  },
                  icon: Icon(Icons.refresh),
                ),
              ),
              /*
              SwitchSettings(
                title: "启用历史版本",
                value: useOldVersion.value!,
                onChanged: (bool newValue) {
                  ref.read(useOldVersionProvider.notifier).set(newValue);
                },
              ),
              */
              useOldVersion.value!
                  ? DropDownSettings<String>(
                      title: "历史版本",
                      items: [
                        ("v1.0", "v1.0"),
                        ("v1.1", "v1.1"),
                        ("v2.0", "v2.0"),
                      ],
                      onSelected: (value) async {
                        // TODO: handle version selection
                      },
                      currentValue: null,
                    )
                  : SwitchSettings(
                      title: t.auto_check_update,
                      value: autoUpdate.value!,
                      onChanged: (bool newValue) {
                        ref
                            .read(databaseAutoUpdateProvider.notifier)
                            .set(newValue);
                      },
                    ),
              // Example data for "历史版本" dropdown
            ],
          ),

          SizedBox(height: 16),

          SubSettingsPage(
            title: t.restore,
            children: [
              CheckSettings(
                title: t.restore_settings,
                child: IconButton(
                  onPressed: () async {
                    await ref.read(resetPrefsProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(t.restore_settings_success)),
                      );
                    }
                  },
                  icon: Icon(Icons.settings_backup_restore),
                ),
              ),
            ],
          ),

          SizedBox(height: 32),
        ],
      ),
    );
  }
}
