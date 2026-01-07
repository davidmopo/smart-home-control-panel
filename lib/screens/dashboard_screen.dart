// lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/device_provider.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isPortrait = mediaQuery.orientation == Orientation.portrait;
    final screenWidth = mediaQuery.size.width;

    // Define breakpoints (adjust as needed)
    final crossAxisCount = screenWidth < 600
        ? 1
        : screenWidth < 900
        ? 2
        : 3; // mobile:1, tablet:2, desktop:3+

    final horizontalPadding = screenWidth > 900 ? 32.0 : 16.0;

    return Consumer<DeviceProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (provider.error != null) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 80,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Something went wrong',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      provider.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 32),
                    FilledButton.icon(
                      onPressed: () => provider.reloadAfterSettingsChange(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final grouped = provider.devicesByRoom;

        if (grouped.isEmpty) {
          return Scaffold(
            appBar: _buildAppBar(context, provider),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.devices_other_outlined,
                      size: 120,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'No devices found',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Connect Home Assistant in Settings\nor sign in to Google Home',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: _buildAppBar(context, provider),
          body: LayoutBuilder(
            builder: (context, constraints) {
              return CustomScrollView(
                slivers: [
                  // Optional: hero-like header on larger screens
                  if (screenWidth > 900)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          24,
                          horizontalPadding,
                          16,
                        ),
                        child: Text(
                          'Smart Home Dashboard',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),

                  SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 8,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final entry = grouped.entries.elementAt(index);
                        final roomName = entry.key;
                        final devices = entry.value;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(0, 24, 0, 12),
                              child: Text(
                                roomName,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: screenWidth > 900
                                        ? 3.2
                                        : 3.8,
                                  ),
                              itemCount: devices.length,
                              itemBuilder: (context, i) {
                                final device = devices[i];
                                return Card(
                                  elevation: 1,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () {
                                      // Optional: navigate to device detail screen later
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          Icon(
                                            _getIcon(
                                              device.domain,
                                              device.source,
                                            ),
                                            size: 36,
                                            color: device.isOn
                                                ? Colors.amber
                                                : Theme.of(
                                                    context,
                                                  ).colorScheme.outline,
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  device.name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: 16,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                Text(
                                                  '${device.domain} • ${device.source == 'home_assistant' ? 'HA' : 'Google'}',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Switch.adaptive(
                                            value: device.isOn,
                                            onChanged: (_) => provider
                                                .toggleDevice(device.entityId),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        );
                      }, childCount: grouped.length),
                    ),
                  ),
                ],
              );
            },
          ),
          floatingActionButton: screenWidth < 600
              ? FloatingActionButton.extended(
                  heroTag: 'google_connect',
                  onPressed: () async {
                    final success = await provider.connectGoogleHome();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          success
                              ? 'Google Home connected'
                              : 'Connection failed',
                        ),
                      ),
                    );
                  },
                  label: const Text('Google Home'),
                  icon: const Icon(Icons.link),
                )
              : null, // On wide screens, consider moving to AppBar or drawer
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        );
      },
    );
  }

  AppBar _buildAppBar(BuildContext context, DeviceProvider provider) {
    return AppBar(
      title: const Text('Smart Home'),
      elevation: 0,
      actions: [
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Settings',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ).then((_) => provider.reloadAfterSettingsChange());
          },
        ),
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Refresh',
          onPressed: () => provider.reloadAfterSettingsChange(),
        ),
      ],
    );
  }

  IconData _getIcon(String domain, String source) {
    if (source == 'google_home') return Icons.home_rounded;
    switch (domain) {
      case 'light':
        return Icons.lightbulb_outline_rounded;
      case 'switch':
        return Icons.power_outlined;
      case 'fan':
        return Icons.air_rounded;
      case 'cover':
        return Icons.blinds_rounded;
      case 'thermostat':
        return Icons.thermostat_rounded;
      default:
        return Icons.devices_other_rounded;
    }
  }
}
