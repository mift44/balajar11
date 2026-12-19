import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

void main() {
  runApp(const MyApp());
}

class Lokasi {
  final String address;
  final double latitude;
  final double longitude;

  Lokasi({
    required this.address,
    required this.latitude,
    required this.longitude,
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Daftar Lokasi',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        scaffoldBackgroundColor: const Color(0xFFF8F9FF),
      ),
      home: const MainPage(),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final List<Lokasi> _daftarLokasi = [];

  Future<void> _bukaPeta() async {
    final hasil = await Navigator.push<Lokasi>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPage(daftarLokasi: List.of(_daftarLokasi)),
      ),
    );
    if (hasil != null) {
      setState(() {
        _daftarLokasi.add(hasil);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Lokasi'),
        backgroundColor: Colors.blue.shade200,
      ),
      body: _daftarLokasi.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.location_off_outlined,
                      size: 48, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'Belum ada lokasi yang ditambahkan.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  Text(
                    'Tekan tombol + untuk memilih lokasi di peta.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _daftarLokasi.length,
              itemBuilder: (context, index) {
                final lokasi = _daftarLokasi[index];
                return ListTile(
                  leading: const Icon(Icons.location_on, color: Colors.red),
                  title: Text(
                    lokasi.address,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text('Latitude: ${lokasi.latitude}',
                          style: const TextStyle(fontSize: 12)),
                      Text('Longitude: ${lokasi.longitude}',
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _bukaPeta,
        child: const Icon(Icons.add_location_alt),
      ),
    );
  }
}

class MapPage extends StatefulWidget {
  final List<Lokasi> daftarLokasi;

  const MapPage({super.key, required this.daftarLokasi});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  bool _loading = false;

  LatLng get _pusatAwal {
    if (widget.daftarLokasi.isNotEmpty) {
      final terakhir = widget.daftarLokasi.last;
      return LatLng(terakhir.latitude, terakhir.longitude);
    }
    return const LatLng(-6.9731, 107.6300);
  }

  Future<String> _ambilAlamat(LatLng titik) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': titik.latitude.toString(),
        'lon': titik.longitude.toString(),
        'accept-language': 'id',
      });
      final respon = await http.get(uri).timeout(const Duration(seconds: 10));
      if (respon.statusCode == 200) {
        final data = jsonDecode(respon.body) as Map<String, dynamic>;
        final nama = data['display_name'];
        if (nama is String && nama.isNotEmpty) {
          return nama;
        }
      }
    } catch (_) {}
    return 'Alamat tidak ditemukan';
  }

  Future<void> _onTapPeta(LatLng titik) async {
    if (_loading) return;
    setState(() {
      _loading = true;
    });
    final alamat = await _ambilAlamat(titik);
    if (!mounted) return;
    Navigator.pop(
      context,
      Lokasi(
        address: alamat,
        latitude: titik.latitude,
        longitude: titik.longitude,
      ),
    );
  }

  Future<void> _lokasiSaya() async {
    try {
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }
      if (izin == LocationPermission.denied ||
          izin == LocationPermission.deniedForever) {
        return;
      }
      final posisi = await Geolocator.getCurrentPosition();
      _mapController.move(LatLng(posisi.latitude, posisi.longitude), 17);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final jumlah = widget.daftarLokasi.length;
    final info = jumlah == 0
        ? 'Ketuk titik pada peta untuk menambahkan lokasi.'
        : 'Menampilkan $jumlah marker. Ketuk peta untuk menambah lokasi baru.';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Lokasi'),
        backgroundColor: Colors.blue.shade200,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _pusatAwal,
              initialZoom: 16,
              onTap: (tapPosition, titik) => _onTapPeta(titik),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.lokasi_app',
              ),
              MarkerLayer(
                markers: widget.daftarLokasi
                    .map(
                      (l) => Marker(
                        point: LatLng(l.latitude, l.longitude),
                        width: 40,
                        height: 40,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Material(
              elevation: 3,
              borderRadius: BorderRadius.circular(8),
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    const Icon(Icons.touch_app, color: Colors.blue, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(info, style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_loading)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _lokasiSaya,
        child: const Icon(Icons.my_location),
      ),
    );
  }
}
