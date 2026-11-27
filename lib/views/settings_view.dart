import 'package:flutter/material.dart';
import 'package:mynotes/widgets/my_notes_app_bar.dart';

class SettingsView extends StatelessWidget {
  final String email;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onSwitchAccount;

  const SettingsView({
    super.key,
    required this.email,
    required this.onThemeModeChanged,
    required this.onSwitchAccount,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: const MyNotesAppBar(title: 'Settings'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Dark theme'),
            value: isDarkMode,
            onChanged: (enabled) {
              onThemeModeChanged(enabled ? ThemeMode.dark : ThemeMode.light);
            },
          ),
          const Divider(),
          Text(
            'Account details',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.email_outlined),
            title: const Text('Email'),
            subtitle: Text(email),
            trailing: TextButton(
              onPressed: onSwitchAccount,
              child: const Text('Switch account'),
            ),
          ),
        ],
      ),
    );
  }
}
