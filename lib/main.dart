import 'package:flutter/material.dart';
// Sesuaikan "ujian_app" dengan nama package/nama proyek baru Anda di pubspec.yaml
import 'package:ujian_app/jadwalsholat.dart'; 

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplikasi Sholat & Cuaca',
      theme: ThemeData(
        primarySwatch: Colors.green,
        useMaterial3: true,
      ),
      // Menjadikan JadwalSholatCuacaScreen sebagai halaman utama saat aplikasi dibuka
      home: const JadwalSholatCuacaScreen(),
      routes: {
        JadwalSholatCuacaScreen.routeName: (context) => const JadwalSholatCuacaScreen(),
      },
    );
  }
}