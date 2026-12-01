
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import 'chat_screen.dart';
import '../../services/chat_service.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  String _getUserName(Map<dynamic, dynamic> userData) {
    final name = userData['name']?.toString().trim() ?? '';
    final username = userData['username']?.toString().trim() ?? '';

    if (name.isNotEmpty) return name;
    if (username.isNotEmpty) return username;

    final email = userData['email']?.toString() ?? '';

    if (email.contains('@')) {
      return email.split('@').first;
    }

    return 'UniThrift User';
  }

  Widget _buildUnreadBadge(int unreadCount) {
    if (unreadCount <= 0) {
      return const SizedBox.shrink();
    }

    return Container(
      constraints: const BoxConstraints(
        minWidth: 22,
        minHeight: 22,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 6,
        vertical: 3,
      ),
      decoration: const BoxDecoration(
        color: primaryColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        unreadCount > 99 ? '99+' : unreadCount.toString(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Confirmation dialog before hiding a conversation.
  Future<bool> _confirmDeleteChat(
      BuildContext context,
      ChatService chatService,
      String chatId,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete Conversation?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'This conversation will be removed from your chat list. '
                'Messages and chat records will remain saved in Firebase.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return false;
    }

    try {
      await chatService.deleteChatForCurrentUser(
        chatId: chatId,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Conversation removed from your chat list.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to delete conversation: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatService = ChatService();
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          title: const Text('Chats'),
        ),
        body: const Center(
          child: Text('Please log in to view your chats.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Chats',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF202124),
          ),
        ),
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: chatService.streamUserChats(currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load chats. Check your connection.',
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            );
          }

          final value = snapshot.data?.snapshot.value;

          if (value == null || value is! Map || value.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 64,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No conversations yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Start a conversation from a product listing.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          final chatIds = value.keys
              .map((key) => key.toString())
              .toList()
              .reversed
              .toList();

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: chatIds.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final chatId = chatIds[index];

              return FutureBuilder<DataSnapshot>(
                future: FirebaseDatabase.instance
                    .ref('chats/$chatId')
                    .get(),
                builder: (context, chatSnapshot) {
                  if (chatSnapshot.hasError ||
                      !chatSnapshot.hasData ||
                      !chatSnapshot.data!.exists) {
                    return const SizedBox.shrink();
                  }

                  final rawChat = chatSnapshot.data!.value;

                  if (rawChat is! Map) {
                    return const SizedBox.shrink();
                  }

                  final chatData =
                  Map<dynamic, dynamic>.from(rawChat);

                  final participantsValue = chatData['participants'];

                  if (participantsValue is! Map) {
                    return const SizedBox.shrink();
                  }

                  final participants =
                  Map<dynamic, dynamic>.from(participantsValue);

                  final otherUsers = participants.keys
                      .map((key) => key.toString())
                      .where((uid) => uid != currentUser.uid)
                      .toList();

                  if (otherUsers.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  final otherUid = otherUsers.first;

                  final productName =
                      chatData['product_name']?.toString() ??
                          'Product conversation';

                  final lastMessage =
                      chatData['last_message']?.toString() ?? '';

                  final lastSenderUid =
                      chatData['last_sender_uid']?.toString() ?? '';

                  final preview = lastMessage.isEmpty
                      ? 'Start a conversation'
                      : lastSenderUid == currentUser.uid
                      ? 'You: $lastMessage'
                      : lastMessage;

                  return FutureBuilder<DataSnapshot>(
                    future: FirebaseDatabase.instance
                        .ref('users/$otherUid')
                        .get(),
                    builder: (context, userSnapshot) {
                      Map<dynamic, dynamic> userData = {};

                      if (userSnapshot.data?.value is Map) {
                        userData = Map<dynamic, dynamic>.from(
                          userSnapshot.data!.value as Map,
                        );
                      }

                      final name = _getUserName(userData);
                      final photo =
                          userData['photo']?.toString() ?? '';

                      // Listen to messages and last read timestamp.
                      return StreamBuilder<DatabaseEvent>(
                        stream: chatService.streamMessages(chatId),
                        builder: (context, messagesSnapshot) {
                          final messagesValue =
                              messagesSnapshot.data?.snapshot.value;

                          return StreamBuilder<DatabaseEvent>(
                            stream: chatService.streamLastReadAt(
                              chatId: chatId,
                              uid: currentUser.uid,
                            ),
                            builder: (context, readSnapshot) {
                              final lastReadValue =
                                  readSnapshot.data?.snapshot.value;

                              final unreadCount =
                              chatService.countUnreadMessages(
                                messagesValue: messagesValue,
                                currentUid: currentUser.uid,
                                lastReadValue: lastReadValue,
                              );

                              return Dismissible(
                                key: ValueKey(chatId),
                                direction:
                                DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(
                                    right: 24,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius:
                                    BorderRadius.circular(16),
                                  ),
                                  child: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                confirmDismiss: (_) {
                                  return _confirmDeleteChat(
                                    context,
                                    chatService,
                                    chatId,
                                  );
                                },
                                child: Card(
                                  color: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(16),
                                    side: const BorderSide(
                                      color: Color(0xFFEEEEF3),
                                    ),
                                  ),
                                  child: ListTile(
                                    contentPadding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    leading: CircleAvatar(
                                      radius: 25,
                                      backgroundColor:
                                      const Color(0xFFE8E7FF),
                                      backgroundImage: photo.isNotEmpty
                                          ? NetworkImage(photo)
                                          : null,
                                      child: photo.isEmpty
                                          ? const Icon(
                                        Icons.person,
                                        color: primaryColor,
                                      )
                                          : null,
                                    ),
                                    title: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 3),
                                        Text(
                                          productName,
                                          maxLines: 1,
                                          overflow:
                                          TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: primaryColor,
                                            fontSize: 12,
                                            fontWeight:
                                            FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          preview,
                                          maxLines: 1,
                                          overflow:
                                          TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: unreadCount > 0
                                                ? Colors.black87
                                                : Colors.grey,
                                            fontSize: 13,
                                            fontWeight: unreadCount > 0
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _buildUnreadBadge(unreadCount),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.chevron_right,
                                          color: Colors.grey,
                                        ),
                                      ],
                                    ),
                                    onLongPress: () {
                                      _confirmDeleteChat(
                                        context,
                                        chatService,
                                        chatId,
                                      );
                                    },
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ChatScreen(
                                            chatId: chatId,
                                            productName: productName,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
