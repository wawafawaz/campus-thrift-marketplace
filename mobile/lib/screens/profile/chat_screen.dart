
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../../services/chat_service.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String productName;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.productName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  final ChatService _chatService = ChatService();

  final TextEditingController _messageController =
  TextEditingController();

  final ScrollController _scrollController = ScrollController();

  StreamSubscription<DatabaseEvent>? _messageSubscription;

  bool _sending = false;
  String? _errorMessage;

  String get _currentUid =>
      FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();

    _markAsRead();

    // Listen for new messages while this chat is open.
    _messageSubscription =
        _chatService.streamMessages(widget.chatId).listen(
              (event) {
            _markAsRead();
          },
          onError: (error) {
            debugPrint('Message read listener error: $error');
          },
        );
  }

  // Mark both chat messages and related notifications as read.
  Future<void> _markAsRead() async {
    if (_currentUid.isEmpty) return;

    try {
      // Update unread message timestamp.
      await _chatService.markChatAsRead(
        chatId: widget.chatId,
      );

      // Update related New Message notifications.
      await _chatService.markChatNotificationsAsRead(
        chatId: widget.chatId,
      );
    } catch (e) {
      debugPrint('Unable to mark chat and notifications as read: $e');
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();

    if (text.isEmpty || _sending) return;

    setState(() {
      _sending = true;
      _errorMessage = null;
    });

    try {
      await _chatService.sendMessage(
        chatId: widget.chatId,
        text: text,
      );

      if (!mounted) return;

      _messageController.clear();

      // Keep the current user's read status updated.
      await _markAsRead();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
        'Message could not be sent. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUid.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: const Center(
          child: Text('Please log in to use Chat.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Chat',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              widget.productName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: _chatService.streamMessages(widget.chatId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load messages.'),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final messages = <Map<String, dynamic>>[];

                final value = snapshot.data?.snapshot.value;

                if (value is Map) {
                  value.forEach((key, item) {
                    if (item is Map) {
                      final message =
                      Map<dynamic, dynamic>.from(item);

                      messages.add({
                        'id': key.toString(),
                        'sender_uid':
                        message['sender_uid']?.toString() ?? '',
                        'text': message['text']?.toString() ?? '',
                        'created_at': message['created_at'],
                      });
                    }
                  });
                }

                messages.sort((a, b) {
                  final timeA = a['created_at'] is num
                      ? (a['created_at'] as num).toInt()
                      : 0;

                  final timeB = b['created_at'] is num
                      ? (b['created_at'] as num).toInt()
                      : 0;

                  return timeA.compareTo(timeB);
                });

                if (messages.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 54,
                            color: Colors.black26,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Start a conversation',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Send a message about this product.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];

                    final isMe =
                        message['sender_uid'] == _currentUid;

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth:
                          MediaQuery.of(context).size.width * 0.75,
                        ),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isMe
                              ? primaryColor
                              : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(
                              isMe ? 16 : 4,
                            ),
                            bottomRight: Radius.circular(
                              isMe ? 4 : 16,
                            ),
                          ),
                        ),
                        child: Text(
                          message['text'] as String,
                          style: TextStyle(
                            color: isMe
                                ? Colors.white
                                : Colors.black87,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
            ),

          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(
                  color: Color(0xFFEAEAEA),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textCapitalization:
                      TextCapitalization.sentences,
                      minLines: 1,
                      maxLines: 4,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: backgroundColor,
                        contentPadding:
                        const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 46,
                    width: 46,
                    child: IconButton.filled(
                      onPressed:
                      _sending ? null : _sendMessage,
                      style: IconButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      icon: _sending
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.send_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
