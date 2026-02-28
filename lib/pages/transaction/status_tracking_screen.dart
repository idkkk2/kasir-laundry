import 'package:flutter/material.dart';

class StatusTrackingScreen extends StatelessWidget {
  const StatusTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.track_changes, size: 80, color: Colors.green),
          SizedBox(height: 20),
          Text(
            'HALAMAN 2: STATUS PESANAN',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            'Fokus: Melihat daftar pesanan dan mengubah status (Proses, Siap Ambil).',
          ),
        ],
      ),
    );
  }
}
