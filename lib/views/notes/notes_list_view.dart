import 'package:flutter/material.dart';
import 'package:mynotes/services/cloud/cloud_note.dart';
import 'package:mynotes/utilities/dialogs/delete_dialog.dart';

typedef NoteCallback = void Function(CloudNote note);

class NotesListView extends StatelessWidget {
  final Iterable<CloudNote> notes;
  final NoteCallback onDeleteNote;
  final NoteCallback onTap;
  final bool isGridView;

  const NotesListView({
    super.key,
    required this.notes,
    required this.onDeleteNote,
    required this.onTap,
    this.isGridView = false,
  });

  Future<void> _confirmDelete(BuildContext context, CloudNote note) async {
    final shouldDelete = await showDeleteDialog(context);
    if (shouldDelete) {
      onDeleteNote(note);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleNotes = notes
        .where((note) => note.hasContent)
        .toList(growable: false);

    if (isGridView) {
      return GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          mainAxisExtent: 160,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: visibleNotes.length,
        itemBuilder: (context, index) {
          final note = visibleNotes[index];
          return Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onTap(note),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          note.previewText,
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        tooltip: 'Delete note',
                        onPressed: () => _confirmDelete(context, note),
                        icon: const Icon(Icons.delete),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 5),
      itemCount: visibleNotes.length,
      itemBuilder: (context, index) {
        final note = visibleNotes[index];
        final colorScheme = Theme.of(context).colorScheme;

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          color: colorScheme.surfaceContainerLow,
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.sticky_note_2_outlined,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            onTap: () => onTap(note),
            title: Text(
              note.previewText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
            ),
            trailing: IconButton(
              tooltip: 'Delete note',
              style: IconButton.styleFrom(foregroundColor: colorScheme.error),
              onPressed: () => _confirmDelete(context, note),
              icon: const Icon(Icons.delete_outline),
            ),
          ),
        );
      },
    );
  }
}
