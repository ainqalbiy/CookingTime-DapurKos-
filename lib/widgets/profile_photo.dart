import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Foto profil bulat. Bila [editable], ketuk untuk mengganti.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({
    super.key,
    required this.fallback,
    this.radius = 56,
    this.editable = true,
    this.backgroundColor = AppColors.mandarin,
  });

  final double radius;
  final bool editable;
  final Color backgroundColor;

  /// Ditampilkan bila belum ada foto.
  final Widget fallback;

  Future<void> _pick(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> doc,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 70,
      );
      if (file == null) return;
      final data = base64Encode(await file.readAsBytes());
      // Satu dokumen Firestore maksimal sekitar 1 MB.
      if (data.length > 700000) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Foto terlalu besar.')),
        );
        return;
      }
      await doc.set({'photo': data}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Gagal menyimpan foto profil: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan foto.')),
      );
    }
  }

  Widget _avatar(String? photo) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      backgroundImage:
          photo == null ? null : MemoryImage(base64Decode(photo)),
      child: photo == null ? fallback : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Saat widget test, Firebase tidak diinisialisasi.
    final user =
        Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;
    if (user == null) return _avatar(null);
    final doc = FirebaseFirestore.instance.collection('users').doc(user.uid);

    final avatar = StreamBuilder(
      stream: doc.snapshots(),
      builder: (context, snapshot) =>
          _avatar(snapshot.data?.data()?['photo'] as String?),
    );
    if (!editable) return avatar;

    return Tooltip(
      message: 'Ganti foto profil',
      child: GestureDetector(
        onTap: () => _pick(context, doc),
        child: Stack(
          children: [
            avatar,
            const Positioned(
              right: 0,
              bottom: 0,
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.mandarin,
                child: Icon(Icons.camera_alt, size: 18, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
