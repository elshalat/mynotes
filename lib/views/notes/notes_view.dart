import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart' show ReadContext;
import 'package:mynotes/constants/routes.dart';
import 'package:mynotes/enums/menu_action.dart';
import 'package:mynotes/services/auth/auth_service.dart';
import 'package:mynotes/services/auth/bloc/auth_bloc.dart';
import 'package:mynotes/services/auth/bloc/auth_event.dart';
import 'package:mynotes/services/cloud/cloud_note.dart';
import 'package:mynotes/services/cloud/firebase_cloud_storage.dart';
import 'package:mynotes/utilities/dialogs/logout_dialog.dart';
import 'package:mynotes/views/notes/notes_list_view.dart';
import 'package:mynotes/views/settings_view.dart';
import 'package:mynotes/widgets/my_notes_app_bar.dart';

class NotesView extends StatefulWidget {
  final ValueChanged<ThemeMode> onThemeModeChanged;

  const NotesView({super.key, required this.onThemeModeChanged});

  @override
  State<NotesView> createState() => _NotesViewState();
}

class _NotesViewState extends State<NotesView> {
  late final FirebaseCloudStorage _notesService;
  late final Stream<Iterable<CloudNote>> _allNotes;
  bool _isGridView = false;
  String get userId => AuthService.firebase().currentUser!.id;

  @override
  void initState() {
    _notesService = FirebaseCloudStorage();
    _allNotes = _notesService.allNotes(ownerUserId: userId);
    super.initState();
  }

  Future<void> _switchAccount() async {
    final shouldLogout = await showLogOutDialog(context);
    if (shouldLogout && mounted) {
      Navigator.of(context).pop();
      context.read<AuthBloc>().add(const AuthEventLogOut());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MyNotesAppBar(
        title: 'Your Notes',
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _isGridView = !_isGridView;
              });
            },
            icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
          ),
          PopupMenuButton<MenuAction>(
            onSelected: (value) async {
              switch (value) {
                case MenuAction.settings:
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => SettingsView(
                        email: AuthService.firebase().currentUser!.email,
                        onThemeModeChanged: widget.onThemeModeChanged,
                        onSwitchAccount: _switchAccount,
                      ),
                    ),
                  );
                case MenuAction.logout:
                  final shouldLogout = await showLogOutDialog(context);
                  if (shouldLogout) {
                    if (context.mounted) {
                      context.read<AuthBloc>().add(const AuthEventLogOut());
                    }
                  }
              }
            },
            itemBuilder: (context) {
              return const [
                PopupMenuItem(
                  value: MenuAction.settings,
                  child: Text('Settings'),
                ),
                PopupMenuItem(value: MenuAction.logout, child: Text('Logout')),
              ];
            },
          ),
        ],
      ),
      body: StreamBuilder(
        stream: _allNotes,
        builder: (context, snapshot) {
          switch (snapshot.connectionState) {
            case ConnectionState.waiting:
            case ConnectionState.active:
              if (snapshot.hasData) {
                final allNotes = snapshot.data as Iterable<CloudNote>;
                return NotesListView(
                  notes: allNotes,
                  isGridView: _isGridView,
                  onDeleteNote: (note) async {
                    await _notesService.deleteNote(
                      documentId: note.documentId,
                      imageUrls: note.imageUrls,
                    );
                  },
                  onTap: (note) {
                    Navigator.of(
                      context,
                    ).pushNamed(createUpdateNoteRoute, arguments: note);
                  },
                );
              } else {
                return Center(child: CircularProgressIndicator());
              }
            default:
              return Center(child: CircularProgressIndicator());
          }
        },
      ),
      floatingActionButton: Theme(
        data: Theme.of(context).copyWith(
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            sizeConstraints: BoxConstraints.tightFor(width: 75, height: 75),
          ),
        ),
        child: FloatingActionButton(
          onPressed: () {
            Navigator.of(context).pushNamed(createUpdateNoteRoute);
          },
          tooltip: 'Create note',
          child: const Icon(Icons.add, size: 36),
        ),
      ),
    );
  }
}
