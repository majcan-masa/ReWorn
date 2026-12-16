import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Izbere sliko iz galerije in jo vrne kot base64 (null = preklicano).
Future<String?> pickProfilePhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 400,
    maxHeight: 400,
    imageQuality: 70,
  );
  if (file == null) return null;

  final bytes = await file.readAsBytes();
  // Firestore dokument je lahko velik največ 1 MB
  if (bytes.length > 500 * 1024) {
    throw Exception('Slika je prevelika.');
  }
  return base64Encode(bytes);
}

class ProfileAvatar extends StatelessWidget {
  final String? photoBase64;
  final double radius;

  const ProfileAvatar({super.key, this.photoBase64, this.radius = 34});

  @override
  Widget build(BuildContext context) {
    final photo = photoBase64;
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFE8EFEA),
      backgroundImage:
          photo == null ? null : MemoryImage(base64Decode(photo)),
      child: photo == null
          ? Icon(Icons.add_a_photo_outlined,
              size: radius * 0.8, color: const Color(0xFF2E4F3E))
          : null,
    );
  }
}