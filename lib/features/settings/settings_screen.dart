import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../access/role_management_screen.dart';
import '../access/user_management_screen.dart';
import '../notifications/notifications_screen.dart';
import 'application_preferences_screen.dart';
import 'business_profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings & Permissions',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          surface(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFFE5E7EB),
                  child: Text(
                    user.name.isEmpty
                        ? 'RS'
                        : user.name.substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        user.email,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        user.roles
                            .map((role) => role.replaceAll('-', ' '))
                            .join(', '),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (user.can('settings.view') || user.can('settings.manage')) ...[
            const SizedBox(height: 24),
            sectionTitle('Business profile'),
            surface(
              padding: EdgeInsets.zero,
              child: _settingRow(
                Icons.business_outlined,
                'View business profile',
                () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const BusinessProfileScreen(),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          sectionTitle('Application preferences'),
          surface(
            padding: EdgeInsets.zero,
            child: _settingRow(
              Icons.tune_outlined,
              'Appearance and layout',
              () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const ApplicationPreferencesScreen(),
                ),
              ),
            ),
          ),
          if (user.can('notifications.view')) ...[
            const SizedBox(height: 24),
            sectionTitle('Notifications'),
            surface(
              padding: EdgeInsets.zero,
              child: _settingRow(
                Icons.notifications_none_rounded,
                'Open notification inbox',
                () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
              ),
            ),
          ],
          if (user.can('users.view') ||
              user.can('users.manage') ||
              user.can('roles.view') ||
              user.can('roles.manage')) ...[
            const SizedBox(height: 24),
            sectionTitle('Users & permissions'),
            surface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  if (user.can('users.view') || user.can('users.manage'))
                    _settingRow(
                      Icons.manage_accounts_outlined,
                      'User Management',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const UserManagementScreen(),
                        ),
                      ),
                    ),
                  if ((user.can('users.view') || user.can('users.manage')) &&
                      (user.can('roles.view') || user.can('roles.manage')))
                    Divider(
                      height: 1,
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  if (user.can('roles.view') || user.can('roles.manage'))
                    _settingRow(
                      Icons.shield_outlined,
                      'Roles & Permissions',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const RoleManagementScreen(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          sectionTitle('Account security'),
          surface(
            padding: EdgeInsets.zero,
            child: _settingRow(
              Icons.lock_outline,
              'Change Password',
              _changePassword,
            ),
          ),
          const SizedBox(height: 24),
          sectionTitle('Support'),
          surface(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _settingRow(
                  Icons.help_outline,
                  'Help & Support',
                  () => _info(
                    'Help & Support',
                    'Contact your business administrator for assistance.',
                  ),
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                _settingRow(
                  Icons.info_outline,
                  'About Application',
                  () => _info(
                    'About',
                    'merchandise business management application',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingRow(IconData icon, String title, VoidCallback onTap) =>
      ListTile(
        leading: Icon(
          icon,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        onTap: onTap,
      );

  void _info(String title, String body) => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Future<void> _changePassword() async {
    final old = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final pageContext = context;
    try {
      await showDialog<void>(
        context: pageContext,
        builder: (dialogContext) {
          var working = false;
          String? errorText;
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) => AlertDialog(
              title: const Text('Change Password'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: old,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Current password',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'New password (12+ characters)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirm password',
                      ),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 10),
                      Text(errorText!, style: const TextStyle(color: red)),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: working
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: working
                      ? null
                      : () async {
                          if (old.text.isEmpty ||
                              next.text.length < 12 ||
                              next.text != confirm.text) {
                            setDialogState(
                              () => errorText =
                                  'Enter your current password and a matching password of at least 12 characters.',
                            );
                            return;
                          }
                          setDialogState(() {
                            working = true;
                            errorText = null;
                          });
                          try {
                            await pageContext
                                .read<AuthController>()
                                .changePassword(
                                  currentPassword: old.text,
                                  password: next.text,
                                  passwordConfirmation: confirm.text,
                                );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            if (pageContext.mounted) {
                              message(
                                pageContext,
                                'Password updated. Other sessions were signed out.',
                              );
                            }
                          } on ApiException catch (error) {
                            if (dialogContext.mounted) {
                              setDialogState(() => errorText = error.message);
                            }
                          } finally {
                            if (dialogContext.mounted) {
                              setDialogState(() => working = false);
                            }
                          }
                        },
                  child: working
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Update'),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      old.dispose();
      next.dispose();
      confirm.dispose();
    }
  }
}
