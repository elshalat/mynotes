import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynotes/services/cloud/cloud_note.dart';
import 'package:mynotes/views/notes/notes_list_view.dart';

void main() {
  testWidgets('Image-only notes remain visible in the notes list', (
    tester,
  ) async {
    const note = CloudNote(
      documentId: 'image-note',
      ownerUserId: 'user',
      text: '\uFFFC',
      content: [
        {
          'insert': {'image': 'https://example.com/note-image.png'},
        },
        {'insert': '\n'},
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotesListView(
            notes: const [note],
            onTap: (_) {},
            onDeleteNote: (_) {},
          ),
        ),
      ),
    );

    expect(note.hasContent, isTrue);
    expect(note.imageUrls, {'https://example.com/note-image.png'});
    expect(find.text('Image'), findsOneWidget);
  });
}
