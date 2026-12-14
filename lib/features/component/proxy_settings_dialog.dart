import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:misora_note/core/network/proxy.dart';
import 'package:misora_note/l10n/app_localizations.dart';

class ProxySettingsDialog extends StatefulWidget {
  final ProxyConfig initial;

  const ProxySettingsDialog({super.key, required this.initial});

  @override
  State<ProxySettingsDialog> createState() => _ProxySettingsDialogState();
}

class _ProxySettingsDialogState extends State<ProxySettingsDialog> {
  late bool _enabled;
  late final TextEditingController _hostController;
  late final TextEditingController _portController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _enabled = widget.initial.enabled;
    _hostController = TextEditingController(text: widget.initial.host);
    _portController = TextEditingController(
      text: widget.initial.port.toString(),
    );
    _usernameController = TextEditingController(text: widget.initial.username);
    _passwordController = TextEditingController(text: widget.initial.password);
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _save() {
    final t = AppLocalizations.of(context)!;
    final host = _hostController.text.trim();
    final port = int.tryParse(_portController.text.trim());

    if (_enabled) {
      if (host.isEmpty) {
        setState(() => _error = t.proxy_host_required);
        return;
      }
      if (port == null || port < 1 || port > 65535) {
        setState(() => _error = t.proxy_port_invalid);
        return;
      }
    }

    Navigator.pop(
      context,
      ProxyConfig(
        enabled: _enabled,
        host: host,
        port: port ?? ProxyConfig.defaultPort,
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(t.proxy_settings),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.proxy_enable),
                value: _enabled,
                onChanged: (value) {
                  setState(() {
                    _enabled = value;
                    _error = null;
                  });
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _hostController,
                decoration: InputDecoration(
                  labelText: t.proxy_host,
                  hintText: t.proxy_host_hint,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _portController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: t.proxy_port,
                  hintText: t.proxy_port_hint,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _usernameController,
                decoration: InputDecoration(labelText: t.proxy_username),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(labelText: t.proxy_password),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: colors.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(onPressed: _save, child: Text(t.apply)),
      ],
    );
  }
}
