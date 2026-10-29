
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class ChatService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Create a chat or return the existing chat ID.
  /// One conversation is created per product and pair of users.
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

    // Add the conversation to both users' inboxes.
    await _database
        .ref('userChats/${user.uid}/$chatId')
        .set(true);

    await _database
        .ref('userChats/$otherUserUid/$chatId')
        .set(true);

    return chatId;
  }

  /// Send a message to an existing conversation.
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

    final messageRef =
    _database.ref('messages/$chatId').push();

    final timestamp = ServerValue.timestamp;

    await messageRef.set({
      'sender_uid': user.uid,
      'text': messageText,
      'created_at': timestamp,
    });

    await chatRef.update({
      'last_message': messageText,
      'last_sender_uid': user.uid,
      'last_message_time': ServerValue.timestamp,
    });
  }

  /// Listen to the chat IDs in the current user's inbox.
  Stream<DatabaseEvent> streamUserChats(String uid) {
    return _database.ref('userChats/$uid').onValue;
  }

  /// Listen to messages in a conversation.
  Stream<DatabaseEvent> streamMessages(String chatId) {
    return _database.ref('messages/$chatId').onValue;
  }

  /// Get a conversation's details.
  Future<DataSnapshot> getChat(String chatId) {
    return _database.ref('chats/$chatId').get();
  }
}
