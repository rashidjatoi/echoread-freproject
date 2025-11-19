import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:echoread/providers/app_provider.dart';
import 'package:echoread/models/user.dart';
import 'package:echoread/services/data_service.dart';
import 'package:echoread/screens/auth/onboarding_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          final user = provider.currentUser;
          if (user == null) {
            return const Center(child: Text('Please sign in to access settings.'));
          }
          
          final preferences = user.preferences;
          
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
                // Quick action: Reset onboarding
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.restart_alt),
                    title: const Text('Mulai ulang Onboarding'),
                    subtitle: const Text('Tampilkan kembali halaman onboarding dari awal'),
                    onTap: () async {
                      await DataService.instance.setOnboardingSeen(false);
                      if (!mounted) return;
                      // Navigate directly to onboarding page 1
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Onboarding direset.')),
                      );
                    },
                  ),
                ),

              // Appearance Section
              Text(
                'Appearance',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              SwitchListTile(
                title: const Text('Dark Mode'),
                subtitle: const Text('Use dark theme'),
                value: preferences.darkMode,
                onChanged: (value) {
                  _updatePreferences(
                    provider,
                    preferences.copyWith(darkMode: value),
                  );
                },
              ),
              
              SwitchListTile(
                title: const Text('High Contrast Mode'),
                subtitle: const Text('Enhanced accessibility'),
                value: preferences.highContrastMode,
                onChanged: (value) {
                  _updatePreferences(
                    provider,
                    preferences.copyWith(highContrastMode: value),
                  );
                },
              ),
              
              ListTile(
                title: const Text('Font Size'),
                subtitle: Text('Current: ${preferences.fontSize.round()}pt'),
                trailing: SizedBox(
                  width: 150,
                  child: Slider(
                    value: preferences.fontSize,
                    min: 12,
                    max: 24,
                    divisions: 6,
                    label: '${preferences.fontSize.round()}pt',
                    onChanged: (value) {
                      _updatePreferences(
                        provider,
                        preferences.copyWith(fontSize: value),
                      );
                    },
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Audio Section
              Text(
                'Audio',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              ListTile(
                title: const Text('Default Audio Speed'),
                subtitle: Text('Current: ${preferences.audioSpeed}x'),
                trailing: SizedBox(
                  width: 150,
                  child: Slider(
                    value: preferences.audioSpeed,
                    min: 0.5,
                    max: 2.0,
                    divisions: 6,
                    label: '${preferences.audioSpeed}x',
                    onChanged: (value) {
                      _updatePreferences(
                        provider,
                        preferences.copyWith(audioSpeed: value),
                      );
                    },
                  ),
                ),
              ),
              
              SwitchListTile(
                title: const Text('Auto Play Next'),
                subtitle: const Text('Automatically play next audio'),
                value: preferences.autoPlayNext,
                onChanged: (value) {
                  _updatePreferences(
                    provider,
                    preferences.copyWith(autoPlayNext: value),
                  );
                },
              ),
              
              const SizedBox(height: 24),
              
              // Accessibility Section
              Text(
                'Accessibility',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              SwitchListTile(
                title: const Text('Voice Navigation'),
                subtitle: const Text('Screen reader support'),
                value: preferences.voiceNavigation,
                onChanged: (value) {
                  _updatePreferences(
                    provider,
                    preferences.copyWith(voiceNavigation: value),
                  );
                },
              ),
              
              const SizedBox(height: 24),
              
              // Notifications Section
              Text(
                'Notifications',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              SwitchListTile(
                title: const Text('Push Notifications'),
                subtitle: const Text('Daily reading reminders'),
                value: preferences.notificationsEnabled,
                onChanged: (value) {
                  _updatePreferences(
                    provider,
                    preferences.copyWith(notificationsEnabled: value),
                  );
                },
              ),
              
              const SizedBox(height: 24),
              
              // Data Section
              Text(
                'Data & Storage',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              ListTile(
                title: const Text('Clear Cache'),
                subtitle: const Text('Free up storage space'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showClearCacheDialog(),
              ),
              
              ListTile(
                title: const Text('Export Data'),
                subtitle: const Text('Download your reading data'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _exportData(),
              ),
            ],
          );
        },
      ),
    );
  }

  void _updatePreferences(AppProvider provider, UserPreferences newPreferences) {
    provider.updateUserPreferences(newPreferences);
  }

  void _showClearCacheDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Cache'),
        content: const Text(
          'This will clear all cached images and temporary files. Your downloaded summaries will not be affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Cache cleared successfully')),
              );
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _exportData() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Export feature will be available soon'),
      ),
    );
  }
}