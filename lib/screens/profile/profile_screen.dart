import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_providers.dart';
import '../../providers/notification_providers.dart';
import '../listings/favorite_listings_screen.dart';
import 'my_listings_screen.dart';
import 'buying_history_screen.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userDataAsync = ref.watch(userByIdProvider(user.uid));
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
          actions: [
            IconButton(
              tooltip: 'Settings',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
      ),
      body: userDataAsync.when(
        data: (userData) => CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                color: Theme.of(context).cardColor,
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).cardColor,
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.08), blurRadius: 16, offset: const Offset(0, 4))],
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
                        ),
                        child: CircleAvatar(
                          radius: 46,
                          backgroundColor: Theme.of(context).cardColor,
                          child: Text(
                            (userData?.name ?? user.displayName ?? 'A')[0].toUpperCase(),
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF6C63FF),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      userData?.name ?? user.displayName ?? 'Autonova User',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).textTheme.titleMedium?.color,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email ?? '',
                      style: TextStyle(
                        color: Theme.of(context).hintColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 12),
                      child: Text(
                        'MY ACCOUNT',
                        style: TextStyle(
                          color: Theme.of(context).hintColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    _buildMenuCard(context, [
                      _ProfileMenuItem(
                        icon: Icons.settings_outlined,
                        iconColor: const Color(0xFF00BFFF),
                        title: 'Settings',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SettingsScreen()),
                        ),
                      ),
                      _ProfileMenuItem(
                        icon: Icons.favorite_outline_rounded,
                        iconColor: const Color(0xFFFF4D6D),
                        title: 'Saved Listings',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => FavoriteListingsScreen(user: user)),
                        ),
                      ),
                      _ProfileMenuItem(
                        icon: Icons.directions_car_rounded,
                        iconColor: const Color(0xFF6C63FF),
                        title: 'My Listings',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => MyListingsScreen(userId: user.uid)),
                        ),
                      ),
                      _ProfileMenuItem(
                        icon: Icons.history_rounded,
                        iconColor: const Color(0xFF00BFFF),
                        title: 'Inquiries & History',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => BuyingHistoryScreen(userId: user.uid)),
                        ),
                      ),
                      _ProfileMenuItem(
                        icon: Icons.notifications_none_rounded,
                        iconColor: const Color(0xFFFFB547),
                        title: 'Notifications',
                        badge: unreadCount > 0 ? unreadCount : null,
                        isLast: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                        ),
                      ),
                    ]),

                    const SizedBox(height: 32),

                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => ref.read(authServiceProvider).signOut(),
                        style: TextButton.styleFrom(
                          backgroundColor: Theme.of(context).cardColor,
                          foregroundColor: const Color(0xFFFF4D6D),
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(color: Theme.of(context).dividerColor),
                          ),
                          elevation: 0,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.logout_rounded, size: 18),
                            SizedBox(width: 8),
                            Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        'Autonova v1.0.0',
                        style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF))),
        error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: Color(0xFFFF4D6D)))),
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context, List<_ProfileMenuItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.1 : 0.04), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(children: items),
    );
  }
}

class _ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;
  final int? badge;
  final bool isLast;

  const _ProfileMenuItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
    this.badge,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            splashColor: iconColor.withValues(alpha: 0.06),
            highlightColor: iconColor.withValues(alpha: 0.03),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: iconColor.withValues(alpha: 0.1),
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: Theme.of(context).textTheme.titleMedium?.color,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: const Color(0xFFFF4D6D),
                      ),
                      child: Text(
                        '$badge',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    )
                  else
                    const Icon(Icons.chevron_right_rounded, color: Color(0xFFCCCCDD), size: 20),
                ],
              ),
            ),
          ),
        ),
        if (!isLast)
          Divider(height: 1, color: Theme.of(context).dividerColor, indent: 70),
      ],
    );
  }
}
