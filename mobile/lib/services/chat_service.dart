
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class ChatService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Create a chat or return the existing chat ID.
  Future<String> getOrCreateChat({
    required String otherUserUid,
    required String productId,
    required String productName,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    if (otherUserUid.isEmpty || otherUserUid == user.uid) {
      throw Exception('You cannot chat with yourself.');
    }

    if (productId.isEmpty) {
      throw Exception('Product ID is missing.');
    }

    final userIds = [user.uid, otherUserUid]..sort();
    final chatId = '${productId}_${userIds[0]}_${userIds[1]}';

    final chatRef = _database.ref('chats/$chatId');
    final snapshot = await chatRef.get();

    if (!snapshot.exists) {
      await chatRef.set({
        'participants': {
          user.uid: true,
          otherUserUid: true,
        },
        'product_id': productId,
        'product_name': productName,
        'last_message': '',
        'last_sender_uid': '',
        'created_at': ServerValue.timestamp,
        'last_message_time': ServerValue.timestamp,
      });
    }

    // Add conversation to both users' inboxes.
    await _database.ref('userChats/${user.uid}/$chatId').set(true);
    await _database.ref('userChats/$otherUserUid/$chatId').set(true);

    return chatId;
  }

  // Send a message and notify the other participant.
  Future<void> sendMessage({
    required String chatId,
    required String text,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    final messageText = text.trim();

    if (messageText.isEmpty) {
      throw Exception('Message cannot be empty.');
    }

    final chatRef = _database.ref('chats/$chatId');
    final chatSnapshot = await chatRef.get();

    if (!chatSnapshot.exists || chatSnapshot.value is! Map) {
      throw Exception('Conversation not found.');
    }

    final chatData = Map<dynamic, dynamic>.from(
      chatSnapshot.value as Map,
    );

    final participantsValue = chatData['participants'];

    if (participantsValue is! Map) {
      throw Exception('Conversation participants are missing.');
    }

    final participants = Map<dynamic, dynamic>.from(
      participantsValue,
    );

    if (participants[user.uid] != true) {
      throw Exception('You are not a participant in this chat.');
    }

    // Find the other participant.
    final recipientUids = participants.entries
        .where(
          (entry) =>
      entry.value == true &&
          entry.key.toString() != user.uid,
    )
        .map((entry) => entry.key.toString())
        .toList();

    // Save message.
    final messageRef = _database.ref('messages/$chatId').push();

    await messageRef.set({
      'sender_uid': user.uid,
      'text': messageText,
      'created_at': ServerValue.timestamp,
    });

    // Update latest conversation information.
    await chatRef.update({
      'last_message': messageText,
      'last_sender_uid': user.uid,
      'last_message_time': ServerValue.timestamp,
    });

    // Make the conversation visible again for participants
    // when a new message is sent.
    for (final entry in participants.entries) {
      if (entry.value == true) {
        final participantUid = entry.key.toString();

        await _database
            .ref('userChats/$participantUid/$chatId')
            .set(true);
      }
    }

    // Create notification for the other participant.
    for (final recipientUid in recipientUids) {
      try {
        await _createChatNotification(
          recipientUid: recipientUid,
          senderUid: user.uid,
          chatId: chatId,
          productId: chatData['product_id']?.toString() ?? '',
          productName:
          chatData['product_name']?.toString() ?? 'Product',
          messageText: messageText,
        );
      } catch (e) {
        // Do not fail message sending if notification creation fails.
      }
    }
  }

  // Hide a conversation from the current user's chat listing.
  // The actual chat and messages remain in Firebase.
  Future<void> deleteChatForCurrentUser({
    required String chatId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    final chatSnapshot = await _database.ref('chats/$chatId').get();

    if (!chatSnapshot.exists || chatSnapshot.value is! Map) {
      throw Exception('Conversation not found.');
    }

    final chatData = Map<dynamic, dynamic>.from(
      chatSnapshot.value as Map,
    );

    final participantsValue = chatData['participants'];

    if (participantsValue is! Map) {
      throw Exception('Conversation participants are missing.');
    }

    final participants = Map<dynamic, dynamic>.from(
      participantsValue,
    );

    if (participants[user.uid] != true) {
      throw Exception('You are not a participant in this chat.');
    }

    // Remove only the current user's inbox reference.
    await _database
        .ref('userChats/${user.uid}/$chatId')
        .remove();
  }

  // Mark the current user's conversation as read.
  Future<void> markChatAsRead({
    required String chatId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    final chatSnapshot = await _database.ref('chats/$chatId').get();

    if (!chatSnapshot.exists || chatSnapshot.value is! Map) {
      throw Exception('Conversation not found.');
    }

    final chatData = Map<dynamic, dynamic>.from(
      chatSnapshot.value as Map,
    );

    final participantsValue = chatData['participants'];

    if (participantsValue is! Map) {
      throw Exception('Conversation participants are missing.');
    }

    final participants = Map<dynamic, dynamic>.from(
      participantsValue,
    );

    if (participants[user.uid] != true) {
      throw Exception('You are not a participant in this chat.');
    }

    await _database
        .ref('chats/$chatId/last_read_at/${user.uid}')
        .set(ServerValue.timestamp);
  }

  // Mark all new-message notifications for this chat as read.
  Future<void> markChatNotificationsAsRead({
    required String chatId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    final notificationRef =
    _database.ref('notifications/${user.uid}');

    final snapshot = await notificationRef.get();

    if (!snapshot.exists || snapshot.value is! Map) {
      return;
    }

    final notifications = Map<dynamic, dynamic>.from(
      snapshot.value as Map,
    );

    final updates = <String, dynamic>{};

    for (final entry in notifications.entries) {
      final notification = entry.value;

      if (notification is! Map) continue;

      final type = notification['type']?.toString() ?? '';
      final notificationChatId =
          notification['chat_id']?.toString() ?? '';
      final isRead = notification['read'] == true;

      if (type == 'new_message' &&
          notificationChatId == chatId &&
          !isRead) {
        updates['${entry.key}/read'] = true;
      }
    }

    if (updates.isNotEmpty) {
      await notificationRef.update(updates);
    }
  }

  // Listen to the current user's last read timestamp.
  Stream<DatabaseEvent> streamLastReadAt({
    required String chatId,
    required String uid,
  }) {
    return _database
        .ref('chats/$chatId/last_read_at/$uid')
        .onValue;
  }

  // Listen to the chat IDs in the current user's inbox.
  Stream<DatabaseEvent> streamUserChats(String uid) {
    return _database.ref('userChats/$uid').onValue;
  }

  // Listen to messages in a conversation.
  Stream<DatabaseEvent> streamMessages(String chatId) {
    return _database.ref('messages/$chatId').onValue;
  }

  // Count unread messages sent by other participants.
  int countUnreadMessages({
    required Object? messagesValue,
    required String currentUid,
    required Object? lastReadValue,
  }) {
    if (messagesValue is! Map || messagesValue.isEmpty) {
      return 0;
    }

    final lastReadAt =
        num.tryParse(lastReadValue?.toString() ?? '') ?? 0;

    int unreadCount = 0;

    for (final entry in messagesValue.entries) {
      final messageValue = entry.value;

      if (messageValue is! Map) continue;

      final message = Map<dynamic, dynamic>.from(messageValue);

      final senderUid = message['sender_uid']?.toString() ?? '';
      final createdAt =
          num.tryParse(message['created_at']?.toString() ?? '') ?? 0;

      // Ignore own messages and messages already read.
      if (senderUid != currentUid && createdAt > lastReadAt) {
        unreadCount++;
      }
    }

    return unreadCount;
  }

  // Create a chat notification in Firebase.
  Future<void> _createChatNotification({
    required String recipientUid,
    required String senderUid,
    required String chatId,
    required String productId,
    required String productName,
    required String messageText,
  }) async {
    final senderSnapshot =
    await _database.ref('users/$senderUid/name').get();

    final senderName =
        senderSnapshot.value?.toString() ?? 'Someone';

    final notificationRef =
    _database.ref('notifications/$recipientUid').push();

    final messagePreview = messageText.length > 80
        ? '${messageText.substring(0, 80)}...'
        : messageText;

    await notificationRef.set({
      'title': 'New Message',
      'message': '$senderName: $messagePreview',
      'type': 'new_message',
      'chat_id': chatId,
      'sender_uid': senderUid,
      'product_id': productId,
      'product_name': productName,
      'created_at': ServerValue.timestamp,
      'read': false,
    });
  }

  // Get a conversation's details.
  Future<DataSnapshot> getChat(String chatId) {
    return _database.ref('chats/$chatId').get();
  }
}
