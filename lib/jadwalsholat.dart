import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class JadwalSholatCuacaScreen extends StatefulWidget {
  static const String routeName = '/jadwal-sholat-cuaca';

  const JadwalSholatCuacaScreen({super.key});

  static void navigateTo(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: routeName),
        builder: (context) => const JadwalSholatCuacaScreen(),
      ),
    );
  }

  @override
  State<JadwalSholatCuacaScreen> createState() => _JadwalSholatCuacaScreenState();
}

class _JadwalSholatCuacaScreenState extends State<JadwalSholatCuacaScreen> {
  // Daftar pilihan kota untuk Dropdown
  final List<String> _daftarKota = [
    'Karanganyar',
    'Surakarta',
    'Jakarta',
    'Bandung',
    'Yogyakarta',
    'Surabaya',
  ];

  String _selectedKota = 'Karanganyar';
  
  // Status State: Loading, Success, Error
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';

  Map<String, String> _jadwalSholat = {};
  
  // Variabel Countdown
  String _sholatBerikutnya = '-';
  String _sisaWaktu = 'Menghitung...';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchJadwalData(_selectedKota);

    // Timer untuk hitung mundur real-time setiap 1 detik
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isLoading && !_hasError) {
        _hitungWaktuSholat();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Fungsi mengambil data dari API Aladhan berdasarkan kota yang dipilih
  Future<void> _fetchJadwalData(String kota) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final url = Uri.parse(
        'https://api.aladhan.com/v1/timingsByCity?city=$kota&country=Indonesia&method=20',
      );
      
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final timings = data['data']['timings'];

        setState(() {
          _jadwalSholat = {
            'Subuh': _bersihkanFormatJam(timings['Fajr']),
            'Dzuhur': _bersihkanFormatJam(timings['Dhuhr']),
            'Ashar': _bersihkanFormatJam(timings['Asr']),
            'Maghrib': _bersihkanFormatJam(timings['Maghrib']),
            'Isya': _bersihkanFormatJam(timings['Isha']),
          };
          _isLoading = false;
        });
        _hitungWaktuSholat();
      } else {
        throw Exception('Gagal memuat data server (${response.statusCode})');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = 'Terjadi kesalahan koneksi. Periksa internet Anda.';
      });
    }
  }

  String _bersihkanFormatJam(String rawTime) {
    return rawTime.split(' ')[0].trim();
  }

  // Logika Hitung Mundur Sholat
  void _hitungWaktuSholat() {
    if (_jadwalSholat.isEmpty) return;

    final now = DateTime.now();
    String sholatTarget = 'Subuh';
    DateTime? waktuTargetDateTime;

    for (var entry in _jadwalSholat.entries) {
      final parts = entry.value.split(':');
      final jam = int.parse(parts[0]);
      final menit = int.parse(parts[1]);

      final targetDateTime = DateTime(now.year, now.month, now.day, jam, menit);

      if (targetDateTime.isAfter(now)) {
        sholatTarget = entry.key;
        waktuTargetDateTime = targetDateTime;
        break;
      }
    }

    // Jika semua sudah lewat hari ini, targetkan Subuh esok hari
    if (waktuTargetDateTime == null) {
      final parts = _jadwalSholat['Subuh']!.split(':');
      final jam = int.parse(parts[0]);
      final menit = int.parse(parts[1]);
      waktuTargetDateTime = DateTime(now.year, now.month, now.day + 1, jam, menit);
      sholatTarget = 'Subuh (Besok)';
    }

    final selisih = waktuTargetDateTime.difference(now);
    final jamSisa = selisih.inHours;
    final menitSisa = selisih.inMinutes % 60;
    final detikSisa = selisih.inSeconds % 60;

    if (mounted) {
      setState(() {
        _sholatBerikutnya = sholatTarget;
        if (jamSisa > 0) {
          _sisaWaktu = '$jamSisa jam $menitSisa menit lagi';
        } else if (menitSisa > 0) {
          _sisaWaktu = '$menitSisa menit $detikSisa detik lagi';
        } else {
          _sisaWaktu = '$detikSisa detik lagi';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Sholat & Cuaca'),
        backgroundColor: const Color(0xFF2E7D32), // Nuansa hijau segar
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Bagian Dropdown Pilihan Kota
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF2E7D32), width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_city, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 12),
                  const Text('Pilih Kota: ', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedKota,
                        isExpanded: true,
                        items: _daftarKota.map((String kota) {
                          return DropdownMenuItem<String>(
                            value: kota,
                            child: Text(kota, style: const TextStyle(fontWeight: FontWeight.w600)),
                          );
                        }).toList(),
                        onChanged: (String? kotaBaru) {
                          if (kotaBaru != null) {
                            setState(() {
                              _selectedKota = kotaBaru;
                            });
                            _fetchJadwalData(kotaBaru); // Ambil data baru saat kota diganti
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Bagian Utama Berdasarkan Status (Loading, Error, Success)
            Expanded(
              child: _buildBodyContent(),
            ),
          ],
        ),
      ),
    );
  }

  // Widget Pemisah Berdasarkan State
  Widget _buildBodyContent() {
    // 1. STATE: LOADING
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF2E7D32)),
            SizedBox(height: 16),
            Text('Memuat jadwal sholat...', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    // 2. STATE: ERROR
    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E7D32)),
              onPressed: () => _fetchJadwalData(_selectedKota),
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: const Text('Coba Lagi', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    // 3. STATE: SUCCESS
    return ListView(
      children: [
        // Banner Hitung Mundur (Countdown)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF2E7D32), width: 1.5),
          ),
          child: Column(
            children: [
              Text(
                'Menuju Sholat $_sholatBerikutnya',
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 6),
              Text(
                _sisaWaktu,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Daftar Waktu Sholat Hari Ini',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),

        // List Jadwal
        ..._jadwalSholat.entries.map((entry) {
          final bool isNext = _sholatBerikutnya.startsWith(entry.key);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            color: isNext ? const Color(0xFFE8F5E9) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: isNext
                  ? const BorderSide(color: Color(0xFF2E7D32), width: 1.5)
                  : BorderSide.none,
            ),
            elevation: 1,
            child: ListTile(
              leading: Icon(
                Icons.access_time_filled,
                color: isNext ? const Color(0xFF2E7D32) : Colors.grey,
              ),
              title: Text(
                entry.key,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isNext ? const Color(0xFF2E7D32) : Colors.black87,
                ),
              ),
              trailing: Text(
                entry.value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isNext ? const Color(0xFF2E7D32) : Colors.black87,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}