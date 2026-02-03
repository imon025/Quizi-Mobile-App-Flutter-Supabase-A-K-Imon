import 'package:flutter/material.dart';
import 'package:quizi_flutter/models/notification.dart';
import 'package:quizi_flutter/services/supabase_service.dart';

class NotificationBell extends StatefulWidget {
  final String userId;
  const NotificationBell({super.key, required this.userId});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final _supabaseService = SupabaseService();
  List<NotificationModel> _notifications = [];

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    try {
      final notifs = await _supabaseService.getNotifications(widget.userId);
      if (mounted) setState(() => _notifications = notifs);
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((n) => !n.isRead).length;

    return Stack(
      children: [
        IconButton(
          icon: Icon(unreadCount > 0 ? Icons.notifications_active : Icons.notifications),
          color: unreadCount > 0 ? Colors.indigo : null,
          onPressed: () => _toggleNotifications(),
        ),
        if (unreadCount > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                '$unreadCount',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  void _toggleNotifications() {
     showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notifications'),
        content: SizedBox(
          width: double.maxFinite,
          child: _notifications.isEmpty
              ? const Center(child: Text('No new notifications'))
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: _notifications.length,
                  itemBuilder: (context, index) {
                    final n = _notifications[index];
                    return ListTile(
                      title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold)),
                      subtitle: Text(n.message),
                      trailing: n.isRead ? null : const CircleAvatar(radius: 4, backgroundColor: Colors.indigo),
                      onTap: () async {
                        if (!n.isRead) {
                          await _supabaseService.markNotificationAsRead(n.id);
                          _fetchNotifications();
                        }
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }
}
