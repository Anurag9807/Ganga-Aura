// Web admin panel: flutter run -d chrome -t lib/main_admin.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(),
      home: const Gate(admin: true, home: Dashboard())));
}

String day(Timestamp t) { final d = t.toDate(); return '${d.day}/${d.month}/${d.year}'; }

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});
  @override
  Widget build(BuildContext context) => RiverBg(
        child: StreamBuilder(
          stream: db.collection('bookings').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, s) {
            if (s.hasError) {
              return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('No access. Add admins/${auth.currentUser?.uid} in Firestore, then sign in again.'),
                TextButton(onPressed: auth.signOut, child: const Text('Sign out')),
              ]));
            }
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final docs = s.data!.docs;
            final revenue = docs.where((d) => d['status'] == 'confirmed').fold<num>(0, (a, d) => a + d['total']);
            return ListView(padding: const EdgeInsets.all(24), children: [
              Row(children: [
                const Expanded(child: Text('Ganga Aura admin', style: TextStyle(fontSize: 30))),
                IconButton(tooltip: 'Sign out', onPressed: auth.signOut, icon: const Icon(Icons.logout)),
              ]),
              const SizedBox(height: 16),
              Wrap(spacing: 16, runSpacing: 16, children: [
                stat('Total bookings', '${docs.length}'),
                stat('Pending', '${docs.where((d) => d['status'] == 'pending').length}'),
                stat('Confirmed revenue', '₹$revenue'),
              ]),
              const SizedBox(height: 24),
              if (docs.isEmpty) const Text('No bookings yet. They appear here as guests book.'),
              for (final d in docs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Glass(child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    children: [
                      Text('${d['email']}\n${d['room']}, ${day(d['checkIn'])} to ${day(d['checkOut'])}, ₹${d['total']}'),
                      DropdownButton<String>(
                        value: d['status'],
                        items: [for (final v in ['pending', 'confirmed', 'cancelled'])
                          DropdownMenuItem(value: v, child: Text(v))],
                        onChanged: (v) => d.reference.update({'status': v}),
                      ),
                    ],
                  )),
                ),
            ]);
          },
        ),
      );

  Widget stat(String label, String value) => SizedBox(width: 220, child: Tilt(child: Glass(
      child: Column(children: [Text(value, style: const TextStyle(fontSize: 30, color: marigold)), Text(label)]))));
}
