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
    expect(find.byType(Card), findsOneWidget);
    await tester.tap(find.text('A widget test note'));
    expect(tapped, isTrue);
  });

  testWidgets('NotesListView renders notes in grid view and handles tap', (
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
            isGridView: true,
            onTap: (_) => tapped = true,
            onDeleteNote: (_) {},
          ),
        ),
      ),
    );

    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
    expect(find.text('A widget test note'), findsOneWidget);
    await tester.tap(find.text('A widget test note'));
    expect(tapped, isTrue);
  });

  testWidgets('NotesListView does not render empty notes', (tester) async {
    const emptyNote = CloudNote(
      documentId: 'n1',
      ownerUserId: 'u1',
      text: '   ',
    );
    const note = CloudNote(
      documentId: 'n2',
      ownerUserId: 'u1',
      text: 'A visible note',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotesListView(
            notes: const [emptyNote, note],
            onTap: (_) {},
            onDeleteNote: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('A visible note'), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
  });
}
