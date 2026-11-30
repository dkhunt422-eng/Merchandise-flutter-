import 'package:flutter/material.dart';

class AppNotification {
  final String title;
  final String message;
  final String time;
  final IconData icon;
  final Color color;
  final Color background;
  bool isRead;

  AppNotification({
    required this.title,
    required this.message,
    required this.time,
    required this.icon,
    required this.color,
    required this.background,
    this.isRead = false,
  });
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color primary = Color(0xFF242424);
  static const Color secondary = Color(0xFF6B7487);
  static const Color borderColor = Color(0xFFE0E4EA);
  static const Color cardColor = Color(0xFFF1F2F5);

  final List<AppNotification> notifications = [
    AppNotification(
      title: 'Low Silver Stock',
      message: 'Fine silver stock is below 5kg. Please reorder.',
      time: '10 mins ago',
      icon: Icons.warning_amber_rounded,
      color: const Color(0xFFFF303A),
      background: const Color(0xFFFFE1E2),
    ),
    AppNotification(
      title: 'Production Completed',
      message: 'Job #402 (Silver Chains) is finished.',
      time: '1 hour ago',
      icon: Icons.check_circle_outline_rounded,
      color: const Color(0xFF00B981),
      background: const Color(0xFFD5FAEA),
    ),
    AppNotification(
      title: 'Pending Approval',
      message: '3 new employee leave requests pending.',
      time: '3 hours ago',
      icon: Icons.access_time_rounded,
      color: const Color(0xFF2678FF),
      background: const Color(0xFFDCEAFF),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 440),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  ...notifications.map(
                    (notification) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _buildNotificationCard(notification),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildMarkAllReadButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Notifications',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: primary,
              letterSpacing: -0.3,
            ),
          ),
        ),
        Material(
          color: const Color(0xFFE5E7EB),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.pop(context),
            child: const SizedBox(
              height: 34,
              width: 34,
              child: Icon(Icons.close_rounded, size: 21, color: primary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationCard(AppNotification notification) {
    return Material(
      color: notification.isRead ? Colors.white : cardColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() => notification.isRead = true);
          _showNotificationDetails(notification);
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 17, 14, 17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: notification.isRead
                  ? borderColor
                  : const Color(0xFFE9EAEE),
            ),
            boxShadow: notification.isRead
                ? []
                : [
                    const BoxShadow(
                      color: Color(0x08000000),
                      blurRadius: 2,
                      offset: Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: notification.background,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  notification.icon,
                  color: notification.color,
                  size: 21,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          notification.time,
                          style: const TextStyle(
                            fontSize: 10,
                            color: secondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      notification.message,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMarkAllReadButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: () {
          setState(() {
            for (final notification in notifications) {
              notification.isRead = true;
            }
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('All notifications marked as read'),
              duration: Duration(seconds: 1),
            ),
          );
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: secondary,
          side: const BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: const Text(
          'Mark all as read',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  void _showNotificationDetails(AppNotification notification) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(notification.title),
        content: Text(notification.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

// Open this popup over any existing screen.
Future<void> showNotificationsPopup(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close notifications',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, animation, secondaryAnimation) {
      return const NotificationsScreen();
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );

      return FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
