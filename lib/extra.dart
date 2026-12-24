import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'main.dart';
import 'ui.dart';

/// Live status alerts while the app is open.
class AlertBell extends StatefulWidget {
  const AlertBell({super.key});
  @override
  State<AlertBell> createState() => _AlertBellState();
}

class _AlertBellState extends State<AlertBell> {
  final subs = <StreamSubscription>[];
  final alerts = <String>[];
  int unread = 0;
  @override
  void initState() {
    super.initState();
    for (final (col, field) in [('bookings', 'room'), ('requests', 'item')]) {
      subs.add(db.collection(col).where('uid', isEqualTo: auth.currentUser!.uid).snapshots().listen((s) {
        for (final c in s.docChanges.where((c) => c.type == DocumentChangeType.modified)) {
          final text = '${c.doc[field]} is now ${c.doc['status']}';
          setState(() { alerts.insert(0, text); unread++; });
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
        }
      }));
    }
  }
  @override
  void dispose() { for (final s in subs) { s.cancel(); } super.dispose(); }
  @override
  Widget build(BuildContext context) => IconButton(
      tooltip: 'Notifications', color: Colors.white,
      onPressed: () {
        setState(() => unread = 0);
        go(context, page('Notifications', [
          if (alerts.isEmpty) const Text('No new updates since you opened the app.'),
          for (final a in alerts) Card(child: ListTile(leading: const Icon(Icons.notifications), title: Text(a))),
        ]));
      },
      icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications)));
}

class Kumbh extends StatelessWidget {
  const Kumbh({super.key});
  @override
  Widget build(BuildContext context) => page('Ardh Kumbh 2027', [
        const Glass(child: Text('Haridwar, 14 January to 20 April 2027. Check official advisories before travelling.')),
        for (final (date, name) in const [('14 Jan', 'Makar Sankranti'), ('6 Feb', 'Mauni Amavasya'), ('11 Feb', 'Basant Panchami'),
          ('20 Feb', 'Magh Purnima'), ('6 Mar', 'Mahashivratri (Amrit Snan)'), ('8 Mar', 'Phalguna Amavasya (Amrit Snan)'),
          ('7 Apr', 'Nav Samvatsar'), ('14 Apr', 'Mesh Sankranti (Amrit Snan)'), ('15 Apr', 'Ram Navami'), ('20 Apr', 'Chaitra Purnima')])
          Card(child: ListTile(leading: Text(date, style: const TextStyle(color: marigold, fontSize: 16)), title: Text(name))),
      ]);
}
