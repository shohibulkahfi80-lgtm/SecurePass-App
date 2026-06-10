import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'dart:convert'; // Untuk utf8

class CekKeamananScreen extends StatefulWidget {
  const CekKeamananScreen({super.key});

  @override
  State<CekKeamananScreen> createState() => _CekKeamananScreenState();
}

class _CekKeamananScreenState extends State<CekKeamananScreen> {
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String _hasilCek = '';
  Color _warnaHasil = Colors.black;
  bool _isPasswordVisible = false;


  Future<void> _cekPasswordBocor() async {
    final password = _passwordController.text;
    if (password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan password yang ingin dicek!')),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _hasilCek = ''; 
    });

    try {
      var bytes = utf8.encode(password);
      var digest = sha1.convert(bytes);
      var hashString = digest.toString().toUpperCase();

      var prefix = hashString.substring(0, 5);
      var suffix = hashString.substring(5);

      var url = Uri.parse('https://api.pwnedpasswords.com/range/$prefix');
      var response = await http.get(url);

      if (response.statusCode == 200) {
        var body = response.body;
        
        if (body.contains(suffix)) {
          var baris = body.split('\r\n');
          var dataCocok = baris.firstWhere((line) => line.startsWith(suffix), orElse: () => '');
          var jumlahBocor = dataCocok.split(':').last;

          setState(() {
            _hasilCek = '⚠️ BAHAYA!\nSandi ini sudah bocor sebanyak $jumlahBocor kali di internet. Jangan gunakan sandi ini!';
            _warnaHasil = Colors.red;
          });
        } else {
          setState(() {
            _hasilCek = '✅ AMAN!\nSandi ini belum pernah ditemukan dalam database kebocoran data.';
            _warnaHasil = Colors.green;
          });
        }
      } else {
        setState(() {
          _hasilCek = 'Gagal menghubungi server. Coba lagi nanti.';
          _warnaHasil = Colors.orange;
        });
      }
    } catch (e) {
      setState(() {
        _hasilCek = 'Terjadi kesalahan jaringan: $e';
        _warnaHasil = Colors.red;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Cek Keamanan Sandi'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(Icons.shield_outlined, size: 80, color: Colors.blueAccent),
            const SizedBox(height: 16),
            const Text(
              'Periksa apakah kata sandi Anda pernah bocor dalam kasus peretasan data di internet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 32),
            
            // KOLOM INPUT PASSWORD
            TextField(
              controller: _passwordController,
              obscureText: !_isPasswordVisible,
              decoration: InputDecoration(
                labelText: 'Masukkan Sandi',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off, color: Colors.grey),
                  onPressed: () {
                    setState(() {
                      _isPasswordVisible = !_isPasswordVisible;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),

            // TOMBOL CEK
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _cekPasswordBocor,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Cek Sekarang', style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            
            const SizedBox(height: 32),

            // KOTAK HASIL PENGECEKAN
            if (_hasilCek.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _warnaHasil.withOpacity(0.1),
                  border: Border.all(color: _warnaHasil),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      _warnaHasil == Colors.green ? Icons.check_circle : Icons.warning_rounded,
                      color: _warnaHasil,
                      size: 32,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        _hasilCek,
                        style: TextStyle(color: _warnaHasil, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}