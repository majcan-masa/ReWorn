import 'package:flutter/material.dart';

// --- PODATKOVNI MODELI (pripravljeni za kasnejši prenos na Firebase) ---
class ClothingItem {
  final String id;
  final String title;
  final String category; // Majice, Hlače, Jakne, Obleke, Dodatki
  final String size; // XS, S, M, L, XL
  final String condition; // Kot novo, Zelo dobro, Dobro, Zadovoljivo
  final String location;
  final String distance;
  final String description;
  final String ownerName;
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
    required this.placeholderColor,
    required this.icon,
    this.isMine = false,
  });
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

  ChatMessage({required this.text, required this.isMe, required this.time});
}