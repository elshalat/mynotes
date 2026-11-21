import 'package:flutter/material.dart';
import 'package:mynotes/services/auth/auth_service.dart';
import 'package:mynotes/services/cloud/cloud_note.dart';
import 'package:mynotes/services/cloud/cloud_storage_exceptions.dart';
import 'package:mynotes/services/cloud/firebase_cloud_storage.dart';
import 'package:mynotes/utilities/dialogs/cannot_share_empty_note_dialog.dart';
import 'package:mynotes/utilities/dialogs/error_dialog.dart';
import 'package:mynotes/utilities/dialogs/generic_dialog.dart';
import 'package:mynotes/utilities/generics/get_arguments.dart';
import 'package:share_plus/share_plus.dart';
import 'package:mynotes/widgets/my_notes_app_bar.dart';

class CreateUpdateNoteView extends StatefulWidget {
  const CreateUpdateNoteView({super.key});

  @override
  State<CreateUpdateNoteView> createState() => _CreateUpdateNoteViewState();
}

class _CreateUpdateNoteViewState extends State<CreateUpdateNoteView> {
  CloudNote? _note;
  late final FirebaseCloudStorage _notesService;
  late final TextEditingController _textController;
  late Future<CloudNote> _noteFuture;
  bool _hasInitializedNote = false;
  bool _isNewNote = false;
  String _originalText = '';

  @override
  void initState() {
    _notesService = FirebaseCloudStorage();
    _textController = TextEditingController();
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasInitializedNote) {
      _hasInitializedNote = true;
      _noteFuture = createOrGetExistingNote(context);
    }
  }

  void _textControllerListener() async {
    final note = _note;
    if (note == null) {
      return;
    }
    final text = _textController.text;
    await _notesService.updateNote(documentId: note.documentId, text: text);
  }

  void _setupTextControllerListener() {
    _textController.removeListener(_textControllerListener);
    _textController.addListener(_textControllerListener);
  }

  Future<CloudNote> createOrGetExistingNote(BuildContext context) async {
    final widgetNote = context.getArgument<CloudNote>();
    if (widgetNote != null) {
      _note = widgetNote;
      _originalText = widgetNote.text;
      _textController.text = widgetNote.text;
      return widgetNote;
    }
    final existingNote = _note;
    if (existingNote != null) {
      return existingNote;
    }
    final currentUser = AuthService.firebase().currentUser!;
    final userId = currentUser.id;
    final newNote = await _notesService.createNewNote(ownerUserId: userId);
    _note = newNote;
    _isNewNote = true;
    _originalText = newNote.text;
    return newNote;
  }

  Future<void> _discardChanges() async {
    if (_textController.text != _originalText) {
      final shouldDiscard = await showGenericDialog<bool>(
        context: context,
        title: 'Discard changes?',
        content: 'Your changes to this note will be removed.',
        optionsBuilder: () => {'Cancel': false, 'Discard': true},
      );
      if (shouldDiscard != true || !mounted) {
        return;
      }
    }

    final note = _note ?? await _noteFuture;
    if (!mounted) {
      return;
    }

    _textController.removeListener(_textControllerListener);
    try {
      if (_isNewNote) {
        await _notesService.deleteNote(documentId: note.documentId);
      } else {
        await _notesService.updateNote(
          documentId: note.documentId,
          text: _originalText,
        );
      }
      if (!mounted) {
        return;
      }
      _note = null;
      Navigator.of(context).pop();
    } on CouldNotDeleteNoteException {
      if (mounted) {
        _setupTextControllerListener();
        await showErrorDialog(context, 'Could not discard this note.');
      }
    } on CouldNotUpdateNoteException {
      if (mounted) {
        _setupTextControllerListener();
        await showErrorDialog(context, 'Could not discard this note.');
      }
    }
  }

  void _deleteNoteIfTextIsEmpty() {
    final note = _note;
    if (_textController.text.isEmpty && note != null) {
      _notesService.deleteNote(documentId: note.documentId);
    }
  }

  void _saveNoteIfTextNotEmpty() async {
    final note = _note;
    final text = _textController.text;
    if (text.isNotEmpty && note != null) {
      await _notesService.updateNote(documentId: note.documentId, text: text);
    }
  }

  @override
  void dispose() {
    _deleteNoteIfTextIsEmpty();
    _saveNoteIfTextNotEmpty();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MyNotesAppBar(
        title: 'New Note',
        actions: [
          IconButton(
            onPressed: () async {
              final text = _textController.text;
              if (_note == null || text.isEmpty) {
                await showCannotShareEmptyDialog(context);
              } else {
                final params = ShareParams(text: text);
                SharePlus.instance.share(params);
              }
            },
            icon: const Icon(Icons.share),
          ),
          IconButton(
            onPressed: _discardChanges,
            icon: const Icon(Icons.close),
            tooltip: 'Discard',
          ),
          IconButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.check),
          ),
        ],
      ),
      body: FutureBuilder(
        future: _noteFuture,
        builder: (context, snapshot) {
          switch (snapshot.connectionState) {
            case ConnectionState.done:
              _setupTextControllerListener();
              return Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: _textController,
                  keyboardType: TextInputType.multiline,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: const InputDecoration(
                    hintText: 'Start typing your note...',
                    border: InputBorder.none,
                  ),
                ),
              );
            default:
              return Center(child: const CircularProgressIndicator());
          }
        },
      ),
    );
  }
}
