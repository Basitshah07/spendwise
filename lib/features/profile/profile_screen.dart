import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utilities/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../providers/app_provider.dart';
import '../savings/savings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          Text('Profile', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 20),

          // Profile header
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    initials(provider.userName),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(provider.userName,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 3),
                      Text(
                        provider.email.isEmpty
                            ? 'No email added'
                            : provider.email,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_rounded,
                      color: AppColors.primaryLight),
                  tooltip: 'Edit profile',
                  onPressed: () => _editProfile(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Quick summary
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Balance',
                  value: money(provider.totalBalance, provider.currency),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniStat(
                  label: 'Transactions',
                  value: '${provider.transactions.length}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniStat(
                  label: 'Savings Goals',
                  value: '${provider.goals.length}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),

          Text('Settings', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.payments_rounded,
                  title: 'Currency',
                  subtitle:
                      '${provider.currency} (${currencyPrefix(provider.currency).trim()})',
                  onTap: () => _pickCurrency(context),
                ),
                Divider(color: scheme.outlineVariant, height: 1, indent: 62),
                _SettingsTile(
                  icon: Icons.dark_mode_rounded,
                  title: 'Theme',
                  subtitle: _themeLabel(provider.themeMode),
                  onTap: () => _pickTheme(context),
                ),
                Divider(color: scheme.outlineVariant, height: 1, indent: 62),
                SwitchListTile(
                  secondary: const _TileIcon(icon: Icons.notifications_rounded),
                  title: const Text('Budget Notifications'),
                  subtitle: const Text('Warn at 75%, 90% and 100% of a budget'),
                  value: provider.notifications,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) =>
                      context.read<AppProvider>().setNotifications(v),
                ),
                Divider(color: scheme.outlineVariant, height: 1, indent: 62),
                _SettingsTile(
                  icon: Icons.savings_rounded,
                  title: 'Savings Goals',
                  subtitle: 'View and manage your goals',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(
                          backgroundColor: Colors.transparent,
                          elevation: 0,
                          title: Text('Savings Goals',
                              style: Theme.of(context).textTheme.titleLarge),
                        ),
                        body: const SavingsView(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),

          Text('Data Management',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.dataset_rounded,
                  title: provider.demoLoaded
                      ? 'Reset Demo Data'
                      : 'Load Demo Data',
                  subtitle: provider.demoLoaded
                      ? 'Clear everything and reload Pakistani sample data'
                      : 'Add sample PKR transactions, budgets and goals',
                  onTap: () => _demoAction(context),
                ),
                Divider(color: scheme.outlineVariant, height: 1, indent: 62),
                _SettingsTile(
                  icon: Icons.delete_forever_rounded,
                  title: 'Clear All Data',
                  subtitle: 'Delete every transaction, budget and goal',
                  titleColor: AppColors.expense,
                  onTap: () => _clearAll(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),

          Text('About', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.info_rounded,
                  title: 'About SpendWise',
                  subtitle: 'Take control of your money.',
                  onTap: () => _about(context),
                ),
                Divider(color: scheme.outlineVariant, height: 1, indent: 62),
                const _SettingsTile(
                  icon: Icons.verified_rounded,
                  title: 'Version',
                  subtitle: '1.0.0',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: Text(
              'SpendWise • Made in Pakistan • Works fully offline',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.system:
        return 'System Default';
    }
  }

  Future<void> _editProfile(BuildContext context) async {
    final provider = context.read<AppProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final nameController = TextEditingController(text: provider.userName);
    final emailController = TextEditingController(text: provider.email);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: appInputDecoration(dialogContext,
                  hint: 'Your name', icon: Icons.person_rounded),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: appInputDecoration(dialogContext,
                  hint: 'Email (optional)', icon: Icons.mail_rounded),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      await provider.updateProfile(nameController.text, emailController.text);
      messenger.showSnackBar(const SnackBar(content: Text('Profile updated.')));
    }
  }

  Future<void> _pickCurrency(BuildContext context) async {
    final provider = context.read<AppProvider>();
    const options = <(String, String)>[
      ('PKR', 'Pakistani Rupee — PKR'),
      ('USD', 'US Dollar — \$'),
      ('EUR', 'Euro — €'),
      ('GBP', 'British Pound — £'),
    ];
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 18, 10, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('Currency',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Text(
                'Changing currency only changes the displayed symbol — amounts are not converted.',
                style: TextStyle(fontSize: 12.5),
              ),
            ),
            for (final o in options)
              ListTile(
                title: Text(o.$2),
                trailing: provider.currency == o.$1
                    ? const Icon(Icons.check_circle_rounded,
                        color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(o.$1),
              ),
          ],
        ),
      ),
    );
    if (picked != null) await provider.setCurrency(picked);
  }

  Future<void> _pickTheme(BuildContext context) async {
    final provider = context.read<AppProvider>();
    const options = <(ThemeMode, String, IconData)>[
      (ThemeMode.dark, 'Dark', Icons.dark_mode_rounded),
      (ThemeMode.light, 'Light', Icons.light_mode_rounded),
      (ThemeMode.system, 'System Default', Icons.phone_android_rounded),
    ];
    final picked = await showModalBottomSheet<ThemeMode>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 18, 10, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Text('Theme',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            for (final o in options)
              ListTile(
                leading: Icon(o.$3),
                title: Text(o.$2),
                trailing: provider.themeMode == o.$1
                    ? const Icon(Icons.check_circle_rounded,
                        color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(o.$1),
              ),
          ],
        ),
      ),
    );
    if (picked != null) await provider.setThemeMode(picked);
  }

  Future<void> _demoAction(BuildContext context) async {
    final provider = context.read<AppProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (!provider.demoLoaded) {
      await provider.loadDemoData();
      messenger.showSnackBar(
          const SnackBar(content: Text('Demo data loaded (PKR).')));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset demo data?'),
        content: const Text(
            'All current transactions, budgets and goals will be cleared and fresh Pakistani demo data will be loaded.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.resetDemoData();
      messenger.showSnackBar(
          const SnackBar(content: Text('Demo data reset (PKR).')));
    }
  }

  Future<void> _clearAll(BuildContext context) async {
    final provider = context.read<AppProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all data?'),
        content: const Text(
            'Every transaction, budget and savings goal will be permanently deleted. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.clearAllData();
      messenger
          .showSnackBar(const SnackBar(content: Text('All data cleared.')));
    }
  }

  void _about(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'SpendWise',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          gradient: AppColors.balanceGradient,
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Icon(Icons.account_balance_wallet_rounded,
            color: Colors.white, size: 30),
      ),
      children: const [
        Text(
          'SpendWise is a premium personal expense tracker built for Pakistan '
          '(PKR by default). Track income and expenses, set monthly budgets, '
          'analyse spending with charts and reach savings goals — fully '
          'offline, with all data stored locally in SQLite.\n\n'
          'University Mobile Application Development semester project.',
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 15.5),
                maxLines: 1),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _TileIcon extends StatelessWidget {
  final IconData icon;
  const _TileIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: AppColors.primaryLight, size: 22),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? titleColor;
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: _TileIcon(icon: icon),
      title: Text(title,
          style: TextStyle(fontWeight: FontWeight.w600, color: titleColor)),
      subtitle: Text(subtitle),
      trailing: onTap == null
          ? null
          : Icon(Icons.chevron_right_rounded,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
      onTap: onTap,
    );
  }
}
