import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'quotes_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final CollectionReference<Map<String, dynamic>> _notes;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream;
  String _query = '';

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser!.uid;
    _notes = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notes');
    _stream = _notes.orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> _run(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } on FirebaseException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e.message ?? 'Database error')),
      );
    }
  }

  Future<bool> _confirm(String title, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _openEditor(
      [QueryDocumentSnapshot<Map<String, dynamic>>? doc]) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => NoteDialog(
        title: doc?.data()['title'] ?? '',
        body: doc?.data()['body'] ?? '',
      ),
    );
    if (result == null || !mounted) return;

    final data = <String, dynamic>{
      ...result,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _run(() async {
      if (doc == null) {
        await _notes.add({...data, 'createdAt': FieldValue.serverTimestamp()});
      } else {
        await doc.reference.update(data);
      }
    });
  }

  String _date(dynamic value) => value is Timestamp
      ? MaterialLocalizations.of(context).formatMediumDate(value.toDate())
      : 'Saving...';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Notes'),
        actions: [
          IconButton(
            tooltip: 'Quotes',
            icon: const Icon(Icons.format_quote),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const QuotesScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              if (await _confirm('Log out?', 'Log out')) {
                await FirebaseAuth.instance.signOut();
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('New note'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search notes',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
            ),
          ),
          Expanded(child: _list()),
        ],
      ),
    );
  }

  Widget _list() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Could not load notes'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs.where((d) {
          final text = '${d.data()['title']} ${d.data()['body']}';
          return text.toLowerCase().contains(_query);
        }).toList();

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.note_alt_outlined, size: 64),
                const SizedBox(height: 8),
                Text(_query.isEmpty ? 'No notes yet' : 'No matching notes'),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final doc = docs[i];
            final data = doc.data();
            return Card(
              child: ListTile(
                title: Text(
                  data['title'] ?? '',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${data['body']}\n${_date(data['createdAt'])}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => _openEditor(doc),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (await _confirm('Delete this note?', 'Delete')) {
                      await _run(() => doc.reference.delete());
                    }
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class NoteDialog extends StatefulWidget {
  const NoteDialog({super.key, required this.title, required this.body});

  final String title;
  final String body;

  @override
  State<NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<NoteDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.title);
  late final _body = TextEditingController(text: widget.body);

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title.isEmpty ? 'New note' : 'Edit note'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Title is required'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _body,
                maxLength: 2000,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Details'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, {
              'title': _title.text.trim(),
              'body': _body.text.trim(),
            });
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}