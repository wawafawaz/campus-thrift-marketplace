
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../services/chat_service.dart';
import 'chat_screen.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return '';

    final milliseconds = int.tryParse(timestamp.toString());
    if (milliseconds == null) return '';

    final date = DateTime.fromMillisecondsSinceEpoch(milliseconds);
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    }
    if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    }
    if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    }

    return '${date.day}/${date.month}/${date.year}';
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'new_order':
        return Icons.shopping_bag_outlined;
      case 'account_approved':
      case 'account_restored':
        return Icons.verified_outlined;
      case 'account_suspended':
      case 'account_banned':
        return Icons.warning_amber_rounded;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _getIconColor(String type) {
    switch (type) {
      case 'new_order':
        return Colors.deepPurple;
      case 'account_approved':
      case 'account_restored':
        return Colors.green;
      case 'account_suspended':
      case 'account_banned':
        return Colors.red;
      default:
        return primaryColor;
    }
  }

  // MARK NOTIFICATION AS READ
  Future<void> _markAsRead(
      String uid,
      String notificationId,
      ) async {
    try {
      await FirebaseDatabase.instance
          .ref('notifications/$uid/$notificationId')
          .update({'read': true});
    } catch (e) {
      debugPrint('Unable to mark notification as read: $e');
    }
  }

  // DELETE ONE NOTIFICATION
  Future<void> _deleteNotification(
      BuildContext context,
      String uid,
      String notificationId,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Notification'),
          content: const Text(
            'Are you sure you want to delete this notification?',
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await FirebaseDatabase.instance
          .ref('notifications/$uid/$notificationId')
          .remove();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification deleted.'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('Unable to delete notification: $e');

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to delete notification.'),
        ),
      );
    }
  }

  // DELETE ALL NOTIFICATIONS FOR ONE CHAT
  Future<void> _deleteChatNotifications(
      BuildContext context,
      String uid,
      List<Map<String, dynamic>> chatNotifications,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Chat Notifications'),
          content: const Text(
            'Delete all new message notifications for this conversation?',
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      final updates = <String, dynamic>{};

      for (final notification in chatNotifications) {
        final id = notification['id'].toString();
        updates[id] = null;
      }

      await FirebaseDatabase.instance
          .ref('notifications/$uid')
          .update(updates);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chat notifications deleted.'),
        ),
      );
    } catch (e) {
      debugPrint('Unable to delete chat notifications: $e');

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to delete notifications.'),
        ),
      );
    }
  }

  // OPEN CHAT
  Future<void> _openChat(
      BuildContext context,
      String chatId,
      String productName,
      ) async {
    if (chatId.isEmpty) return;

    try {
      final chatService = ChatService();

      // Mark all notifications belonging to this chat as read.
      await chatService.markChatNotificationsAsRead(
        chatId: chatId,
      );

      if (!context.mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: chatId,
            productName: productName,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Unable to open chat notification: $e');

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open conversation.'),
        ),
      );
    }
  }

  // OPEN OTHER NOTIFICATIONS
  Future<void> _openOtherNotification(
      BuildContext context,
      String uid,
      Map<String, dynamic> data,
      ) async {
    final id = data['id'].toString();
    final type = (data['type'] ?? '').toString();

    await _markAsRead(uid, id);

    if (!context.mounted) return;

    if (type == 'new_order') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Order details navigation will be connected next.',
          ),
        ),
      );
    }
  }

  // EMPTY STATE
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 65,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 14),
            const Text(
              'All caught up!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF202124),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'You have no new notifications.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // GROUPED NEW MESSAGE SECTION
  Widget _buildNewMessagesSection(
      BuildContext context,
      String uid,
      Map<String, List<Map<String, dynamic>>> groupedMessages,
      ) {
    int totalUnreadMessages = 0;

    for (final messages in groupedMessages.values) {
      totalUnreadMessages += messages.length;
    }

    if (totalUnreadMessages == 0) {
      return const SizedBox.shrink();
    }

    final chatEntries = groupedMessages.entries.toList();

    chatEntries.sort((a, b) {
      final timeA = int.tryParse(
        (a.value.first['created_at'] ?? '0').toString(),
      ) ??
          0;

      final timeB = int.tryParse(
        (b.value.first['created_at'] ?? '0').toString(),
      ) ??
          0;

      return timeB.compareTo(timeA);
    });

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 5,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            12,
            0,
            12,
            12,
          ),
          leading: Container(
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.mark_chat_unread_outlined,
              color: primaryColor,
              size: 23,
            ),
          ),
          title: const Text(
            'New Messages',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF202124),
            ),
          ),
          subtitle: Text(
            '$totalUnreadMessages unread messages',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  totalUnreadMessages > 99
                      ? '99+'
                      : '$totalUnreadMessages',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.keyboard_arrow_down),
            ],
          ),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 6),

            ...chatEntries.map((entry) {
              final chatId = entry.key;
              final messages = entry.value;

              final latest = messages.first;
              final message = (
                  latest['message'] ??
                      'You have received a new message.'
              ).toString();

              final productName = (
                  latest['product_name'] ??
                      'Product'
              ).toString();

              final messageCount = messages.length;

              final senderMessage = message.contains(':')
                  ? message.substring(
                0,
                message.indexOf(':'),
              )
                  : 'New message';

              return Dismissible(
                key: ValueKey('chat_$chatId'),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) async {
                  await _deleteChatNotifications(
                    context,
                    uid,
                    messages,
                  );

                  return false;
                },
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    color: Colors.white,
                  ),
                ),
                child: GestureDetector(
                  onLongPress: () {
                    _deleteChatNotifications(
                      context,
                      uid,
                      messages,
                    );
                  },
                  child: Material(
                    color: const Color(0xFFF8F9FB),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        _openChat(
                          context,
                          chatId,
                          productName,
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 21,
                              backgroundColor:
                              primaryColor.withValues(alpha: 0.1),
                              child: const Icon(
                                Icons.chat_bubble_outline,
                                color: primaryColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 11),

                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    senderMessage,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF202124),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    message,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    productName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 8),

                            Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primaryColor,
                                    borderRadius:
                                    BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '$messageCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                const Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // NORMAL NOTIFICATION CARD
  Widget _buildNotificationCard(
      BuildContext context,
      String uid,
      Map<String, dynamic> data,
      ) {
    final id = data['id'].toString();
    final type = (data['type'] ?? '').toString();
    final title = (data['title'] ?? 'Notification').toString();
    final message = (data['message'] ?? '').toString();

    return Dismissible(
      key: ValueKey(id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        await _deleteNotification(
          context,
          uid,
          id,
        );

        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 25),
        color: Colors.red,
        child: const Icon(
          Icons.delete_outline,
          color: Colors.white,
          size: 25,
        ),
      ),
      child: GestureDetector(
        onLongPress: () {
          _deleteNotification(
            context,
            uid,
            id,
          );
        },
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: () {
              _openOtherNotification(
                context,
                uid,
                data,
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 23,
                    backgroundColor:
                    _getIconColor(type).withValues(alpha: 0.12),
                    child: Icon(
                      _getIcon(type),
                      color: _getIconColor(type),
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 13),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF202124),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          message,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          _formatDate(data['created_at']),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  const Icon(
                    Icons.circle,
                    color: primaryColor,
                    size: 8,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please log in to view notifications.'),
        ),
      );
    }

    final notificationRef =
    FirebaseDatabase.instance.ref('notifications/${user.uid}');

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: Color(0xFF202124),
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(
          color: Color(0xFF202124),
        ),
      ),

      body: StreamBuilder<DatabaseEvent>(
        stream: notificationRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load notifications.'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            );
          }

          final raw = snapshot.data?.snapshot.value;

          final List<Map<String, dynamic>> unreadNotifications = [];

          if (raw is Map) {
            for (final entry in raw.entries) {
              if (entry.value is! Map) continue;

              final data = Map<String, dynamic>.from(
                entry.value as Map,
              );

              // Only show unread notifications.
              if (data['read'] == true) continue;

              data['id'] = entry.key.toString();
              unreadNotifications.add(data);
            }
          }

          unreadNotifications.sort((a, b) {
            final timeA = int.tryParse(
              (a['created_at'] ?? '0').toString(),
            ) ??
                0;

            final timeB = int.tryParse(
              (b['created_at'] ?? '0').toString(),
            ) ??
                0;

            return timeB.compareTo(timeA);
          });

          // Separate chat notifications from other notifications.
          final Map<String, List<Map<String, dynamic>>>
          groupedMessages = {};

          final otherNotifications =
          <Map<String, dynamic>>[];

          for (final notification in unreadNotifications) {
            final type =
            (notification['type'] ?? '').toString();

            if (type == 'new_message') {
              final chatId =
              (notification['chat_id'] ?? '').toString();

              if (chatId.isNotEmpty) {
                groupedMessages.putIfAbsent(
                  chatId,
                      () => [],
                );

                groupedMessages[chatId]!.add(notification);
              }
            } else {
              otherNotifications.add(notification);
            }
          }

          if (unreadNotifications.isEmpty) {
            return _buildEmptyState();
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 25),
            children: [
              // GROUPED CHAT MESSAGES
              _buildNewMessagesSection(
                context,
                user.uid,
                groupedMessages,
              ),

              // OTHER NOTIFICATIONS
              if (otherNotifications.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    18,
                    16,
                    8,
                  ),
                  child: Text(
                    'Other Notifications',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),

                ...otherNotifications.map(
                      (notification) {
                    return _buildNotificationCard(
                      context,
                      user.uid,
                      notification,
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
