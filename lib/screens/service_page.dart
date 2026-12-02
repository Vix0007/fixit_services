import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import 'auth_form.dart';

const serviceIcons = <String, IconData>{
  'plumbing': Icons.plumbing,
  'electrical': Icons.electrical_services,
  'cleaning': Icons.cleaning_services,
  'carpenter': Icons.carpenter,
  'painting': Icons.format_paint,
  'aircond': Icons.ac_unit,
  'gardening': Icons.yard,
  'repair': Icons.build,
};

typedef ServiceDoc = QueryDocumentSnapshot<Map<String, dynamic>>;

class ServicePage extends StatefulWidget {
  const ServicePage({super.key});

  @override
  State<ServicePage> createState() => _ServicePageState();
}

class _ServicePageState extends State<ServicePage> {
  final _col = FirebaseFirestore.instance.collection('services');
  User? get _user => FirebaseAuth.instance.currentUser;

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
  }

  Future<void> _openForm({ServiceDoc? doc}) async {
    final title = TextEditingController(text: doc?.data()['title'] ?? '');
    final desc = TextEditingController(text: doc?.data()['description'] ?? '');
    String icon = doc?.data()['icon'] ?? 'repair';
    final form = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(doc == null ? 'Add Service' : 'Edit Service'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: SizedBox(
                width: 360,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Service title'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Title is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: desc,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Description'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Description is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: icon,
                    decoration: const InputDecoration(labelText: 'Icon'),
                    items: [
                      for (final e in serviceIcons.entries)
                        DropdownMenuItem(
                          value: e.key,
                          child: Row(children: [
                            Icon(e.value, color: kTeal),
                            const SizedBox(width: 10),
                            Text(e.key),
                          ]),
                        ),
                    ],
                    onChanged: (v) => setD(() => icon = v!),
                  ),
                ]),
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                final data = {
                  'title': title.text.trim(),
                  'description': desc.text.trim(),
                  'icon': icon,
                };
                try {
                  if (doc == null) {
                    await _col.add({
                      ...data,
                      'ownerId': _user!.uid,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                  } else {
                    await doc.reference.update(data);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    showMsg(context,
                        doc == null ? 'Service added' : 'Service updated');
                  }
                } on FirebaseException catch (e) {
                  if (mounted) showMsg(context, e.message ?? e.code, error: true);
                }
              },
              child: Text(doc == null ? 'Add' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(ServiceDoc doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete service?'),
        content: Text('"${doc.data()['title']}" will be removed permanently.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Colors.red[700],
                minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await doc.reference.delete();
      if (mounted) showMsg(context, 'Service deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please log in first.')));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Services'),
        automaticallyImplyLeading: false,
        backgroundColor: kTeal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
              tooltip: 'Logout',
              icon: const Icon(Icons.logout),
              onPressed: _logout),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kOrange,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Service'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Signed in as ${user.email}',
                    style: TextStyle(color: Colors.grey[700])),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _col.where('ownerId', isEqualTo: user.uid).snapshots(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(child: Text('Error: ${snap.error}'));
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snap.data!.docs.toList()
                    ..sort((a, b) {
                      final ta = a.data()['createdAt'] as Timestamp?;
                      final tb = b.data()['createdAt'] as Timestamp?;
                      if (ta == null || tb == null) return 0;
                      return tb.compareTo(ta);
                    });
                  if (docs.isEmpty) {
                    return const Center(
                        child: Text('No services yet. Tap "Add Service".'));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                    itemCount: docs.length,
                    itemBuilder: (_, i) {
                      final d = docs[i];
                      final m = d.data();
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: kTeal.withValues(alpha: 0.12),
                            child: Icon(serviceIcons[m['icon']] ?? Icons.build,
                                color: kTeal),
                          ),
                          title: Text(m['title'] ?? '',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(m['description'] ?? ''),
                          trailing:
                              Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit),
                                onPressed: () => _openForm(doc: d)),
                            IconButton(
                                tooltip: 'Delete',
                                icon: Icon(Icons.delete, color: Colors.red[700]),
                                onPressed: () => _delete(d)),
                          ]),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
