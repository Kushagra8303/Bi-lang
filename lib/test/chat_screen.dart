import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/UserModel.dart';
import 'chatControler.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late UserModel otherUser;
  final ChatController chatCtrl = ChatController();
  final TextEditingController msgCtrl = TextEditingController();

  UserModel? myUser;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Receive UserModel from Navigator
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is UserModel) {
      otherUser = args;
    } else {
      otherUser = UserModel(id: "", name: "Unknown");
    }

    // Load current user info
    String myId = FirebaseAuth.instance.currentUser!.uid;

    myUser = UserModel(
      id: myId,
      name: FirebaseAuth.instance.currentUser!.displayName ?? "",
      email: FirebaseAuth.instance.currentUser!.email ?? "",
      profileImage: FirebaseAuth.instance.currentUser!.photoURL ?? "",
    );
  }

  @override
  Widget build(BuildContext context) {
    String myId = FirebaseAuth.instance.currentUser?.uid ?? "";

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              backgroundImage: (otherUser.profileImage != null &&
                  otherUser.profileImage!.isNotEmpty)
                  ? NetworkImage(otherUser.profileImage!)
                  : null,
              child: (otherUser.profileImage == null ||
                  otherUser.profileImage!.isEmpty)
                  ? const Icon(Icons.person, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 10),
            Text(otherUser.name ?? ""),
          ],
        ),
      ),
      body: Column(
        children: [
          // ---------------- MESSAGE LIST ----------------
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: chatCtrl.getMessages(otherUser.id!),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text("No messages yet",
                        style: TextStyle(color: Colors.white54)),
                  );
                }

                var docs = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var data = docs[index].data() as Map<String, dynamic>;
                    bool isMe = data["senderId"] == myId;

                    return Align(
                      alignment:
                      isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.symmetric(
                            vertical: 5, horizontal: 10),
                        decoration: BoxDecoration(
                          color: isMe
                              ? Colors.blueGrey.shade700
                              : Colors.grey.shade800,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          data["message"] ?? "",
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // ---------------- MESSAGE INPUT ----------------
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            color: const Color(0xFF2B3040),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: msgCtrl,
                    decoration: InputDecoration(
                      hintText: "Type message...",
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFF0D141C),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.white),
                  onPressed: () async {
                    final message = msgCtrl.text.trim();

                    if (message.isEmpty ||
                        otherUser.id == null ||
                        otherUser.id!.isEmpty) {
                      print("Cannot send message");
                      return;
                    }

                    try {
                      await chatCtrl.sendMessage(
                        me: myUser!,
                        other: otherUser,
                        message: message,
                      );

                      msgCtrl.clear();
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text("Failed to send message: $e")),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
