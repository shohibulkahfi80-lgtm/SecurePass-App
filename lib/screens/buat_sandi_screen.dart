import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';

import '../services/encryption_service.dart'; 

class BuatSandiScreen extends StatefulWidget {
  const BuatSandiScreen({super.key});

  @override
  State<BuatSandiScreen> createState() => _BuatSandiScreenState();
}

class _BuatSandiScreenState extends State<BuatSandiScreen> {
  final _kataDasarController = TextEditingController();
  String _sandiDihasilkan = '';
  double _kekuatanSandi = 0.0; 

  void _buatSandiKuat() {
    String input = _kataDasarController.text.trim();
    
    if (input.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Masukkan kata dasar atau tanggal lahir dulu!')));
      return;
    }

    String hasil = '';
    bool hurufBesarGantian = true; 
    final random = Random();

    for (int i = 0; i < input.length; i++) {
      String huruf = input[i].toLowerCase();


      if (huruf == 'a') {
        hasil += '@';
      } else if (huruf == 'i') {
        hasil += '1';
      } else if (huruf == 's') {
        hasil += '\$';
      } else if (huruf == 'e') {
        hasil += '3';
      } else if (huruf == 'o') {
        hasil += '0';
      } else if (huruf == 'g') {
        hasil += '9';
      } else if (huruf == 'b') {
        hasil += '8';
      } else if (huruf == 't') {
        hasil += '7';
      } else if (huruf == ' ') {
        hasil += '_';
      } else {

        if (int.tryParse(huruf) != null) {
          hasil += huruf; 
        } else {
          hasil += hurufBesarGantian ? input[i].toUpperCase() : input[i].toLowerCase();
          hurufBesarGantian = !hurufBesarGantian; 
        }
      }
    }


    if (hasil.length < 8) {
      hasil += '!${random.nextInt(99)}x';
    }

    setState(() {
      _sandiDihasilkan = hasil;
      _kekuatanSandi = 1.0; 
    });

    FocusScope.of(context).unfocus(); 
  }

  // FUNGSI SIMPAN LANGSUNG KE BRANKAS (POP-UP)
  void _simpanKeBrankas() {
    final platformController = TextEditingController();
    final usernameController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20, right: 20, top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Simpan Sandi Keren Ini!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
    
              Container(
                padding: const EdgeInsets.all(10),
                width: double.infinity,
                decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(8)),
                child: Text(_sandiDihasilkan, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2)),
              ),
              const SizedBox(height: 16),
              TextField(controller: platformController, decoration: const InputDecoration(labelText: 'Untuk Aplikasi Apa? (Misal: Facebook)', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: usernameController, decoration: const InputDecoration(labelText: 'Email / Username', border: OutlineInputBorder())),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity, height: 45,
                child: ElevatedButton(
                  onPressed: () async {
                    if (platformController.text.isNotEmpty) {
                      final user = FirebaseAuth.instance.currentUser;
                      await FirebaseFirestore.instance.collection('passwords').add({
                        'platform': platformController.text.trim(),
                        'username': usernameController.text.trim(),
                        'password': EncryptionService.kunciSandi(_sandiDihasilkan),
                        'isCompromised': false,
                        'isMuted': false,
                        'userId': user?.uid,
                      });
                      
                      if (context.mounted) {
                        Navigator.pop(context); 
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Sandi berhasil masuk ke Brankas!'), backgroundColor: Colors.green));

                        setState(() {
                          _sandiDihasilkan = '';
                          _kataDasarController.clear();
                          _kekuatanSandi = 0.0;
                        });
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                  child: const Text('Simpan Sekarang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Buat Sandi Kuat'), backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 1),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ubah kata-kata yang mudah Anda ingat menjadi kata sandi super kuat ala Hacker!', style: TextStyle(color: Colors.grey, fontSize: 15)),
            const SizedBox(height: 24),
            
            TextField(
              controller: _kataDasarController,
              decoration: const InputDecoration(
                labelText: 'Masukkan Kata Dasar / Tanggal',
                hintText: 'Misal: 17agustus atau namakucingku',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.text_fields),
              ),
            ),
            const SizedBox(height: 16),
            
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton.icon(
                onPressed: _buatSandiKuat,
                icon: const Icon(Icons.auto_fix_high, color: Colors.white),
                label: const Text('Sulap Jadi Sandi Kuat!', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              ),
            ),
            
            const SizedBox(height: 32),

            // KOTAK HASIL GENERATE PASSWORD
            if (_sandiDihasilkan.isNotEmpty) ...[
              const Text('Hasil Sandi Anda:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  border: Border.all(color: Colors.blueAccent, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(_sandiDihasilkan, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 2)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, color: Colors.blueAccent),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _sandiDihasilkan));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sandi disalin ke Clipboard!')));
                          },
                        )
                      ],
                    ),
                    const SizedBox(height: 10),

                    LinearProgressIndicator(value: _kekuatanSandi, backgroundColor: Colors.grey[300], color: Colors.green, minHeight: 8),
                    const SizedBox(height: 4),
                    const Align(alignment: Alignment.centerRight, child: Text('Sangat Kuat', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12))),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),
              
              // TOMBOL SIMPAN KE BRANKAS
              SizedBox(
                width: double.infinity, height: 50,
                child: OutlinedButton.icon(
                  onPressed: _simpanKeBrankas,
                  icon: const Icon(Icons.save),
                  label: const Text('Simpan ke Brankas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blueAccent,
                    side: const BorderSide(color: Colors.blueAccent, width: 2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}