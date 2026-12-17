
import 'package:flutter/material.dart';

class ClothingItem {
  final String id;
  final String title;
  final String category;
  final String size;
  final String condition;
  final String location;
  final String distance;
  final String description;
  final String ownerName;

  // Podatki za Firebase
  final String ownerId;
  final String? imageBase64;
  final DateTime? createdAt;

  // UI podatki – teh ne shranjujemo v Firestore
  final Color placeholderColor;
  final IconData icon;
  final bool isMine;

  ClothingItem({
    required this.id,
    required this.title,
    required this.category,
    required this.size,
    required this.condition,
    required this.location,
    this.distance = '1 km',
    required this.description,
    required this.ownerName,
    this.ownerId = '',
    this.imageBase64,
    this.createdAt,
    required this.placeholderColor,
    required this.icon,
    this.isMine = false,
  });

  // Pretvorba oblačila v podatke za Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'category': category,
      'size': size,
      'condition': condition,
      'location': location,
      'description': description,
      'ownerName': ownerName,
      'ownerId': ownerId,
      'imageBase64': imageBase64,
      'createdAt': createdAt ?? DateTime.now(),
    };
  }

  // Pretvorba podatkov iz Firestore nazaj v objekt
  factory ClothingItem.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    final rawDate = data['createdAt'];

    return ClothingItem(
      id: id,
      title: data['title'] ?? '',
      category: data['category'] ?? '',
      size: data['size'] ?? '',
      condition: data['condition'] ?? '',
      location: data['location'] ?? '',
      description: data['description'] ?? '',
      ownerName: data['ownerName'] ?? '',
      ownerId: data['ownerId'] ?? '',
      imageBase64: data['imageBase64'],
      createdAt: rawDate == null
          ? null
          : rawDate is DateTime
              ? rawDate
              : rawDate.toDate(),
      placeholderColor: const Color(0xFFD5DDD6),
      icon: Icons.checkroom,
      isMine: false,
    );
  }
}

class ChatThread {
  final String userName;
  final String itemTitle;
  final List<ChatMessage> messages;

  ChatThread({
    required this.userName,
    required this.itemTitle,
    required this.messages,
  });
}

class ChatMessage {
  final String text;
  final bool isMe;
  final String time;

  ChatMessage({
    required this.text,
    required this.isMe,
    required this.time,
  });
}
