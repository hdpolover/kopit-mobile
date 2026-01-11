import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/env_config.dart';
import '../../../../core/extensions/context_extensions.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/env_config.dart';
import '../../../../core/extensions/context_extensions.dart';

class ClipboardDrawer extends StatelessWidget {
  const ClipboardDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer( // Using standard Drawer to have full control without forced selection index of NavigationDrawer
      backgroundColor: context.colorScheme.surface,
      elevation: 0,
      width: 300,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildHeader(context),
                const SizedBox(height: 8),
                _buildDrawerItem(
                  context,
                  icon: Icons.dashboard_rounded,
                  label: 'Clipboard',
                  isSelected: true,
                  onTap: () => Navigator.pop(context),
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.analytics_outlined,
                  label: 'Analytics',
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/analytics');
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  child: Divider(color: context.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                ),
                _buildSectionHeader(context, 'Account & Preferences'),
                _buildDrawerItem(
                  context,
                  icon: Icons.person_outline,
                  label: 'Profile',
                  onTap: () {
                    Navigator.pop(context);
                    // TODO: Navigate to Profile
                  },
                ),
                 _buildDrawerItem(
                  context,
                  icon: Icons.card_membership_outlined,
                  label: 'Subscriptions',
                  onTap: () {
                    Navigator.pop(context);
                    // TODO: Navigate to Subscriptions
                  },
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/settings');
                  },
                ),
                 Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  child: Divider(color: context.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                ),
                _buildSectionHeader(context, 'Support'),
                _buildDrawerItem(
                  context,
                  icon: Icons.help_outline,
                  label: 'Help & Guide',
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/help');
                  },
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.info_outline,
                  label: 'About',
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: EnvConfig.appName,
                      applicationVersion: '1.0.0',
                      applicationIcon: Icon(Icons.content_paste_rounded, color: context.colorScheme.primary),
                      children: [
                        const Text('A smart clipboard manager for your productivity.'),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          // Optional footer version
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'v1.0.0',
              style: context.textTheme.labelSmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 64, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.content_paste_rounded,
              size: 32,
              color: context.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            EnvConfig.appName,
            style: context.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: context.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Smart & Clean',
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 4, 28, 12),
      child: Text(
        title,
        style: context.textTheme.labelSmall?.copyWith(
          color: context.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildDrawerItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    final colorScheme = context.colorScheme;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: isSelected ? colorScheme.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(28), // Stadium border radius
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 24,
                  color: isSelected ? colorScheme.onSecondaryContainer : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: context.textTheme.labelLarge?.copyWith(
                    color: isSelected ? colorScheme.onSecondaryContainer : colorScheme.onSurfaceVariant,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
