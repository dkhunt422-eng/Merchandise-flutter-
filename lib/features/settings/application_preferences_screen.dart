import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import 'app_preferences_controller.dart';

class ApplicationPreferencesScreen extends StatefulWidget {
  const ApplicationPreferencesScreen({super.key});

  @override
  State<ApplicationPreferencesScreen> createState() =>
      _ApplicationPreferencesScreenState();
}

class _ApplicationPreferencesScreenState
    extends State<ApplicationPreferencesScreen> {
  String? _themeMode;
  bool? _compactMode;
  bool _edited = false;

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<AppPreferencesController>();
    if (preferences.isLoaded && !_edited) {
      _themeMode = preferences.themeModeName;
      _compactMode = preferences.compactMode;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Application preferences')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.surface,
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Appearance',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _themeMode,
                    decoration: const InputDecoration(
                      labelText: 'Theme',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'system',
                        child: Text('System default'),
                      ),
                      DropdownMenuItem(value: 'light', child: Text('Light')),
                      DropdownMenuItem(value: 'dark', child: Text('Dark')),
                    ],
                    onChanged: preferences.isSaving
                        ? null
                        : (value) => setState(() {
                            _edited = true;
                            _themeMode = value;
                          }),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Compact layout'),
                    subtitle: const Text('Reduce spacing across the app.'),
                    value: _compactMode ?? false,
                    onChanged: preferences.isSaving
                        ? null
                        : (value) => setState(() {
                            _edited = true;
                            _compactMode = value;
                          }),
                  ),
                  if (preferences.error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      preferences.error!,
                      style: const TextStyle(color: Color(0xFFE64755)),
                    ),
                    TextButton.icon(
                      onPressed: preferences.isLoading
                          ? null
                          : () => preferences.loadForUser(
                              context.read<AuthController>().user?.id,
                              force: true,
                            ),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry loading preferences'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: preferences.isSaving || preferences.isLoading
                        ? null
                        : _save,
                    icon: preferences.isSaving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      preferences.isSaving ? 'Saving...' : 'Save preferences',
                    ),
                  ),
                  if (preferences.isLoading) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final preferences = context.read<AppPreferencesController>();
    try {
      await preferences.save(
        themeMode: _themeMode ?? 'system',
        compactMode: _compactMode ?? false,
      );
      if (mounted) {
        setState(() => _edited = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Preferences saved.')));
      }
    } catch (_) {
      // The controller exposes the API error in the screen state.
    }
  }
}
