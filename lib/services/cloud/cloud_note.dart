import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:mynotes/services/cloud/cloud_storage_constants.dart';

@immutable
class CloudNote {
  final String documentId;
  final String ownerUserId;
  final String text;
  final List<dynamic>? content;

  const CloudNote({
    required this.documentId,
    required this.ownerUserId,
    required this.text,
    this.content,
  });

  CloudNote.fromSnapshot(QueryDocumentSnapshot<Map<String, dynamic>> snapshot)
    : documentId = snapshot.id,
      ownerUserId = snapshot.data()[ownerUserIdFieldName],
      text = snapshot.data()[textFieldName] as String,
      content = snapshot.data()[contentFieldName] as List<dynamic>?;

  Set<String> get imageUrls {
    final urls = <String>{};
    for (final operation in content ?? const []) {
      if (operation is! Map) {
        continue;
      }
      final insert = operation['insert'];
      if (insert is Map && insert['image'] is String) {
        urls.add(insert['image'] as String);
      }
    }
    return urls;
  }

  bool get hasContent =>
      text.replaceAll('\uFFFC', '').trim().isNotEmpty || imageUrls.isNotEmpty;

  String get previewText {
    final readableText = text.replaceAll('\uFFFC', '').trim();
    return readableText.isEmpty && imageUrls.isNotEmpty
        ? 'Image'
        : readableText;
  }
}
