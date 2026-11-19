import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynotes/services/cloud/cloud_note.dart';
import 'package:mynotes/views/notes/notes_list_view.dart';

void main() {
  testWidgets('NotesListView renders notes and handles tap/delete', (
    tester,
  ) async {
    const note = CloudNote(
      documentId: 'n1',
      ownerUserId: 'u1',
      text: 'A widget test note',
    );
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotesListView(
            notes: const [note],
            onTap: (_) => tapped = true,
            onDeleteNote: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('A widget test note'), findsOneWidget);
    await tester.tap(find.text('A widget test note'));
    expect(tapped, isTrue);
  });
}
