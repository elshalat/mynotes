import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mynotes/services/auth/auth_service.dart';
import 'package:mynotes/services/cloud/cloud_note.dart';
import 'package:mynotes/services/cloud/cloud_storage_exceptions.dart';
import 'package:mynotes/services/cloud/firebase_cloud_storage.dart';
import 'package:mynotes/services/cloud/note_image_storage.dart';
import 'package:mynotes/utilities/dialogs/cannot_share_empty_note_dialog.dart';
import 'package:mynotes/utilities/dialogs/error_dialog.dart';
import 'package:mynotes/utilities/dialogs/generic_dialog.dart';
import 'package:mynotes/utilities/generics/get_arguments.dart';
import 'package:mynotes/widgets/my_notes_app_bar.dart';
import 'package:share_plus/share_plus.dart';

class CreateUpdateNoteView extends StatefulWidget {
  const CreateUpdateNoteView({super.key});

  @override
  State<CreateUpdateNoteView> createState() => _CreateUpdateNoteViewState();
}

class _CreateUpdateNoteViewState extends State<CreateUpdateNoteView> {
  static const _maximumImageSize = 10 * 1024 * 1024;
  static const _clearFormat = '__clear__';

  CloudNote? _note;
  late final FirebaseCloudStorage _notesService;
  late final QuillController _controller;
  late final FocusNode _editorFocusNode;
  late final ScrollController _editorScrollController;
  late Future<CloudNote> _noteFuture;
  StreamSubscription<DocChange>? _documentSubscription;
  Future<void> _saveQueue = Future<void>.value();
  Timer? _saveDebounce;
  bool _hasInitializedNote = false;
  bool _hasInitializedDocument = false;
  bool _isNewNote = false;
  bool _isToolbarVisible = false;
  bool _isUploadingImage = false;
  bool _didCloseExplicitly = false;
  String _originalText = '';
  String _originalDocumentJson = '';
  List<dynamic>? _originalContent;
  final Set<String> _originalImageUrls = {};
  final Set<String> _uploadedImageUrls = {};

  @override
  void initState() {
    _notesService = FirebaseCloudStorage();
    _controller = QuillController.basic();
    _editorFocusNode = FocusNode();
    _editorScrollController = ScrollController();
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

  Future<CloudNote> createOrGetExistingNote(BuildContext context) async {
    final widgetNote = context.getArgument<CloudNote>();
    if (widgetNote != null) {
      _note = widgetNote;
      _originalText = widgetNote.text;
      _originalContent = widgetNote.content == null
          ? null
          : List<dynamic>.from(widgetNote.content!);
      _originalImageUrls.addAll(widgetNote.imageUrls);
      return widgetNote;
    }
    final existingNote = _note;
    if (existingNote != null) {
      return existingNote;
    }
    final currentUser = AuthService.firebase().currentUser!;
    final newNote = await _notesService.createNewNote(
      ownerUserId: currentUser.id,
    );
    _note = newNote;
    _isNewNote = true;
    _originalText = newNote.text;
    return newNote;
  }

  Document _documentForNote(CloudNote note) {
    final content = note.content;
    if (content != null) {
      return Document.fromJson(content);
    }

    final operations = <Map<String, dynamic>>[];
    if (note.text.isNotEmpty) {
      operations.add({'insert': note.text});
    }
    if (!note.text.endsWith('\n')) {
      operations.add({'insert': '\n'});
    }
    return Document.fromJson(operations);
  }

  void _initializeDocument(CloudNote note) {
    if (_hasInitializedDocument) {
      return;
    }
    final document = _documentForNote(note);
    _controller.document = document;
    _originalDocumentJson = _encodeDocument();
    _documentSubscription = _controller.changes.listen((_) {
      _saveDebounce?.cancel();
      _saveDebounce = Timer(
        const Duration(milliseconds: 500),
        _enqueueNoteSave,
      );
    });
    _hasInitializedDocument = true;
  }

  String _encodeDocument() =>
      jsonEncode(_controller.document.toDelta().toJson());

  List<dynamic> _currentContent() => _controller.document.toDelta().toJson();

  String _currentText() =>
      _controller.document.toPlainText().replaceAll('\uFFFC', '');

  Set<String> _imageUrlsIn(List<dynamic> content) {
    final urls = <String>{};
    for (final operation in content) {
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

  bool _hasDocumentContent(List<dynamic> content, String text) =>
      text.replaceAll('\uFFFC', '').trim().isNotEmpty ||
      _imageUrlsIn(content).isNotEmpty;

  void _enqueueNoteSave() {
    final note = _note;
    if (note == null) {
      return;
    }
    final content = _currentContent();
    final text = _currentText();
    if (!_hasDocumentContent(content, text)) {
      return;
    }

    _saveQueue = _saveQueue.then((_) async {
      try {
        await _notesService.updateNote(
          documentId: note.documentId,
          text: text,
          content: content,
        );
      } on CouldNotUpdateNoteException catch (error, stackTrace) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not save this note.')),
          );
        } else {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stackTrace,
              library: 'note editor',
              context: ErrorDescription('while saving a note'),
            ),
          );
        }
      }
    });
  }

  Future<void> _flushPendingSave() async {
    _saveDebounce?.cancel();
    _enqueueNoteSave();
    await _saveQueue;
  }

  Future<void> _discardChanges() async {
    if (!_hasInitializedDocument) {
      return;
    }
    if (_encodeDocument() != _originalDocumentJson) {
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

    _controller.readOnly = true;
    await _documentSubscription?.cancel();
    _documentSubscription = null;
    _saveDebounce?.cancel();
    await _saveQueue;

    try {
      if (_isNewNote) {
        await _notesService.deleteNote(
          documentId: note.documentId,
          imageUrls: _uploadedImageUrls,
        );
      } else {
        await _notesService.updateNote(
          documentId: note.documentId,
          text: _originalText,
          content: _originalContent,
        );
        await _deleteImageUrls(_uploadedImageUrls);
      }
      if (!mounted) {
        return;
      }
      _note = null;
      _didCloseExplicitly = true;
      Navigator.of(context).pop();
    } on CouldNotDeleteNoteException {
      if (mounted) {
        _controller.readOnly = false;
        _setupDocumentListener();
        await showErrorDialog(context, 'Could not discard this note.');
      }
    } on CouldNotUpdateNoteException {
      if (mounted) {
        _controller.readOnly = false;
        _setupDocumentListener();
        await showErrorDialog(context, 'Could not discard this note.');
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        _controller.readOnly = false;
        _setupDocumentListener();
        await showErrorDialog(
          context,
          'Could not remove an image: ${error.message ?? error.code}',
        );
      }
    } on NoteImageStorageException catch (error) {
      if (mounted) {
        _controller.readOnly = false;
        _setupDocumentListener();
        await showErrorDialog(context, error.message);
      }
    }
  }

  void _setupDocumentListener() {
    _documentSubscription ??= _controller.changes.listen((_) {
      _saveDebounce?.cancel();
      _saveDebounce = Timer(
        const Duration(milliseconds: 500),
        _enqueueNoteSave,
      );
    });
  }

  Future<void> _saveAndClose() async {
    final note = _note ?? await _noteFuture;
    if (!mounted) {
      return;
    }
    await _flushPendingSave();

    final content = _currentContent();
    final text = _currentText();
    final currentImageUrls = _imageUrlsIn(content);
    try {
      if (_hasDocumentContent(content, text)) {
        await _notesService.updateNote(
          documentId: note.documentId,
          text: text,
          content: content,
        );
        await _deleteImageUrls({
          ..._originalImageUrls.difference(currentImageUrls),
          ..._uploadedImageUrls.difference(currentImageUrls),
        });
      } else {
        await _notesService.deleteNote(
          documentId: note.documentId,
          imageUrls: {..._originalImageUrls, ..._uploadedImageUrls},
        );
        _note = null;
      }
      if (mounted) {
        _didCloseExplicitly = true;
        Navigator.of(context).pop();
      }
    } on CouldNotUpdateNoteException {
      if (mounted) {
        await showErrorDialog(context, 'Could not save this note.');
      }
    } on CouldNotDeleteNoteException {
      if (mounted) {
        await showErrorDialog(context, 'Could not save this note.');
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        await showErrorDialog(
          context,
          'Could not remove an image: ${error.message ?? error.code}',
        );
      }
    } on NoteImageStorageException catch (error) {
      if (mounted) {
        await showErrorDialog(context, error.message);
      }
    }
  }

  Future<void> _deleteImageUrls(Iterable<String> urls) async {
    for (final url in urls) {
      await NoteImageStorage().delete(url);
      _uploadedImageUrls.remove(url);
      _originalImageUrls.remove(url);
    }
  }

  Future<void> _addImage() async {
    if (_isUploadingImage || !_hasInitializedDocument) {
      return;
    }
    setState(() {
      _isUploadingImage = true;
    });

    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image == null || !mounted) {
        return;
      }

      final bytes = await image.readAsBytes();
      if (!mounted) {
        return;
      }
      if (bytes.length > _maximumImageSize) {
        await showErrorDialog(context, 'Choose an image smaller than 10 MB.');
        return;
      }

      final note = _note ?? await _noteFuture;
      if (!mounted) {
        return;
      }
      final extension = image.name.contains('.')
          ? image.name.split('.').last.toLowerCase()
          : 'jpg';
      if (!const {
        'jpg',
        'jpeg',
        'png',
        'gif',
        'webp',
        'heic',
        'bmp',
      }.contains(extension)) {
        await showErrorDialog(
          context,
          'Choose a JPEG, PNG, GIF, WebP, HEIC, or BMP image.',
        );
        return;
      }
      final contentType = switch (extension) {
        'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'gif' => 'image/gif',
        'webp' => 'image/webp',
        'heic' => 'image/heic',
        'bmp' => 'image/bmp',
        _ => 'image/jpeg',
      };
      final imageUrl = await NoteImageStorage().upload(
        bytes: bytes,
        noteId: note.documentId,
        contentType: contentType,
      );
      _uploadedImageUrls.add(imageUrl);

      final selection = _controller.selection;
      _controller
        ..skipRequestKeyboard = true
        ..replaceText(
          selection.start,
          selection.end - selection.start,
          BlockEmbed.image(imageUrl),
          null,
        )
        ..moveCursorToPosition(selection.start + 1);
    } on FirebaseException catch (error) {
      if (mounted) {
        await showErrorDialog(
          context,
          'Could not upload image: ${error.message ?? error.code}',
        );
      }
    } on NoteImageStorageException catch (error) {
      if (mounted) {
        await showErrorDialog(context, error.message);
      }
    } on PlatformException catch (error) {
      if (mounted) {
        await showErrorDialog(
          context,
          'Could not select image: ${error.message ?? error.code}',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
      }
    }
  }

  Future<void> _showFormatPicker({
    required String title,
    required List<(String, String)> options,
    required Attribute attribute,
  }) async {
    final value = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final (label, optionValue) in options)
              ListTile(
                title: Text(label),
                onTap: () => Navigator.of(context).pop(optionValue),
              ),
          ],
        ),
      ),
    );
    if (value != null && mounted) {
      _controller.formatSelection(
        Attribute.clone(attribute, value == _clearFormat ? null : value),
      );
      _editorFocusNode.requestFocus();
    }
  }

  Widget _toolbarButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    bool selected = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: selected ? colorScheme.secondaryContainer : null,
          foregroundColor: selected
              ? colorScheme.onSecondaryContainer
              : colorScheme.onSurface,
        ),
        icon: Icon(icon, size: 20),
      ),
    );
  }

  Widget _buildFormattingToolbar() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final attributes = _controller.getSelectionStyle().attributes;
        final alignment = attributes[Attribute.align.key]?.value;
        return SizedBox(
          width: 52,
          child: Card(
            margin: EdgeInsets.zero,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 480),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _toolbarButton(
                      icon: Icons.undo,
                      tooltip: 'Undo',
                      onPressed: _controller.hasUndo ? _controller.undo : null,
                    ),
                    _toolbarButton(
                      icon: Icons.redo,
                      tooltip: 'Redo',
                      onPressed: _controller.hasRedo ? _controller.redo : null,
                    ),
                    _toolbarButton(
                      icon: Icons.format_bold,
                      tooltip: 'Bold',
                      selected: attributes.containsKey(Attribute.bold.key),
                      onPressed: () =>
                          _controller.formatSelection(Attribute.bold),
                    ),
                    _toolbarButton(
                      icon: Icons.format_italic,
                      tooltip: 'Italic',
                      selected: attributes.containsKey(Attribute.italic.key),
                      onPressed: () =>
                          _controller.formatSelection(Attribute.italic),
                    ),
                    _toolbarButton(
                      icon: Icons.font_download_outlined,
                      tooltip: 'Font',
                      onPressed: () => _showFormatPicker(
                        title: 'Font',
                        attribute: Attribute.font,
                        options: const [
                          ('Default', _clearFormat),
                          ('Sans serif', 'sans-serif'),
                          ('Serif', 'serif'),
                          ('Monospace', 'monospace'),
                        ],
                      ),
                    ),
                    _toolbarButton(
                      icon: Icons.format_size,
                      tooltip: 'Font size',
                      onPressed: () => _showFormatPicker(
                        title: 'Font size',
                        attribute: Attribute.size,
                        options: const [
                          ('Default', _clearFormat),
                          ('12', '12'),
                          ('14', '14'),
                          ('16', '16'),
                          ('18', '18'),
                          ('24', '24'),
                          ('32', '32'),
                        ],
                      ),
                    ),
                    _toolbarButton(
                      icon: Icons.format_align_left,
                      tooltip: 'Align left',
                      selected: alignment == 'left',
                      onPressed: () =>
                          _controller.formatSelection(Attribute.leftAlignment),
                    ),
                    _toolbarButton(
                      icon: Icons.format_align_center,
                      tooltip: 'Align center',
                      selected: alignment == 'center',
                      onPressed: () => _controller.formatSelection(
                        Attribute.centerAlignment,
                      ),
                    ),
                    _toolbarButton(
                      icon: Icons.format_align_right,
                      tooltip: 'Align right',
                      selected: alignment == 'right',
                      onPressed: () =>
                          _controller.formatSelection(Attribute.rightAlignment),
                    ),
                    _toolbarButton(
                      icon: Icons.format_align_justify,
                      tooltip: 'Justify',
                      selected: alignment == 'justify',
                      onPressed: () => _controller.formatSelection(
                        Attribute.justifyAlignment,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _persistWhenDisposed() {
    final note = _note;
    if (note == null || _didCloseExplicitly || !_hasInitializedDocument) {
      return;
    }
    final content = _currentContent();
    final text = _currentText();
    if (_hasDocumentContent(content, text)) {
      _enqueueNoteSave();
      _saveDebounce?.cancel();
      return;
    }

    final imageUrls = {..._originalImageUrls, ..._uploadedImageUrls};
    _saveQueue = _saveQueue.then((_) async {
      try {
        await _notesService.deleteNote(
          documentId: note.documentId,
          imageUrls: imageUrls,
        );
      } on CouldNotDeleteNoteException catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'note editor',
            context: ErrorDescription('while deleting an empty note'),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _documentSubscription?.cancel();
    _saveDebounce?.cancel();
    _persistWhenDisposed();
    _controller.dispose();
    _editorFocusNode.dispose();
    _editorScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MyNotesAppBar(
        title: 'New Note',
        actions: [
          IconButton(
            onPressed: _addImage,
            tooltip: 'Add image',
            icon: _isUploadingImage
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.image_outlined),
          ),
          IconButton(
            onPressed: () async {
              if (!_hasInitializedDocument) {
                return;
              }
              final text = _currentText().trim();
              if (text.isEmpty) {
                await showCannotShareEmptyDialog(context);
              } else {
                SharePlus.instance.share(ShareParams(text: text));
              }
            },
            tooltip: 'Share',
            icon: const Icon(Icons.share),
          ),
          IconButton(
            onPressed: _hasInitializedDocument ? _discardChanges : null,
            icon: const Icon(Icons.close),
            tooltip: 'Discard',
          ),
          IconButton(
            onPressed: _hasInitializedDocument ? _saveAndClose : null,
            icon: const Icon(Icons.check),
            tooltip: 'Save',
          ),
        ],
      ),
      body: FutureBuilder<CloudNote>(
        future: _noteFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              snapshot.hasData) {
            _initializeDocument(snapshot.data!);
            return Stack(
              children: [
                Positioned.fill(
                  child: QuillEditor(
                    controller: _controller,
                    focusNode: _editorFocusNode,
                    scrollController: _editorScrollController,
                    config: QuillEditorConfig(
                      expands: true,
                      placeholder: 'Start typing your note...',
                      padding: const EdgeInsets.fromLTRB(12, 12, 76, 12),
                      embedBuilders: FlutterQuillEmbeds.defaultEditorBuilders(),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 8,
                  bottom: 0,
                  child: SafeArea(
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isToolbarVisible) _buildFormattingToolbar(),
                          if (_isToolbarVisible) const SizedBox(width: 8),
                          FloatingActionButton.small(
                            heroTag: 'note-formatting-toolbar',
                            onPressed: () => setState(() {
                              _isToolbarVisible = !_isToolbarVisible;
                            }),
                            tooltip: _isToolbarVisible
                                ? 'Close formatting toolbar'
                                : 'Open formatting toolbar',
                            child: Icon(
                              _isToolbarVisible
                                  ? Icons.close
                                  : Icons.text_fields,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Could not open this note.'));
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }
}
