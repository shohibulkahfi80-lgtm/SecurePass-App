import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'dart:convert';

import '../services/encryption_service.dart';
import '../models/password_model.dart';
import '../providers/password_provider.dart';
import '../services/notif_service.dart';
import '../services/fcm_service.dart';

class BrankasSandiScreen extends StatefulWidget {
  const BrankasSandiScreen({super.key});

  @override
  State<BrankasSandiScreen> createState() => _BrankasSandiScreenState();
}

class _BrankasSandiScreenState extends State<BrankasSandiScreen> {
  final Set<String> _visiblePasswordIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Provider.of<PasswordProvider>(
        context,
        listen: false,
      ).fetchPasswords();

      _jalankanAutoScanHarian();
    });
  }

  // FUNGSI AUTO-SCAN HARIAN
  Future<void> _jalankanAutoScanHarian() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? waktuTerakhir = prefs.getString('waktu_scan_terakhir');
    DateTime sekarang = DateTime.now();

    bool harusScan = false;

    if (waktuTerakhir == null) {
      harusScan = true;
    } else {
      DateTime waktuScanLalu = DateTime.parse(waktuTerakhir);

      if (sekarang.difference(waktuScanLalu).inHours >= 24) {
        harusScan = true;
      }
    }

    if (harusScan) {
      debugPrint("Menjalankan Auto-Scan Harian...");

      if (!mounted) return;
      final listSandi = Provider.of<PasswordProvider>(
        context,
        listen: false,
      ).passwords;
      if (listSandi.isEmpty) return;

      int jumlahBocor = 0;

      for (var item in listSandi) {
        var bytes = utf8.encode(item.password);
        var hashString = sha1.convert(bytes).toString().toUpperCase();
        var prefix = hashString.substring(0, 5);
        var suffix = hashString.substring(5);

        try {
          var response = await http.get(
            Uri.parse('https://api.pwnedpasswords.com/range/$prefix'),
          );
          if (response.statusCode == 200 && response.body.contains(suffix)) {
            jumlahBocor++;

            if (!item.isCompromised && item.id != null) {
              await FirebaseFirestore.instance
                  .collection('passwords')
                  .doc(item.id)
                  .update({'isCompromised': true});
            }
          }
        } catch (e) {
          debugPrint('Error auto-scan: $e');
        }
        await Future.delayed(const Duration(seconds: 2));
      }

      await prefs.setString('waktu_scan_terakhir', sekarang.toIso8601String());

      if (jumlahBocor > 0 && mounted) {
        Provider.of<PasswordProvider>(context, listen: false).fetchPasswords();

        SharedPreferences prefsNotif = await SharedPreferences.getInstance();
        bool notifAktif = prefsNotif.getBool('notif_global_aktif') ?? true;

        if (notifAktif) {
          NotifService.tampilkanNotif(
            '⚠️ Peringatan Keamanan Otomatis!',
            'Sistem mendeteksi $jumlahBocor sandi di Brankas Anda telah bocor. Segera periksa!',
          );
        } else {
          debugPrint(
            "Ada sandi bocor, tapi Notifikasi Global sedang dimatikan.",
          );
        }
      }
    }
  }

  // FUNGSI POP-UP FORM TAMBAH DATA
  void _tampilkanPopUpForm() {
    final platformController = TextEditingController();
    final usernameController = TextEditingController();
    final passwordController = TextEditingController();
    bool isMuted = false;
    bool isPasswordVisible = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tambah Sandi Baru',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: platformController,
                    decoration: const InputDecoration(
                      labelText: 'Platform (Misal: Instagram)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: usernameController,
                    decoration: const InputDecoration(
                      labelText: 'Email / Username',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passwordController,
                    obscureText: !isPasswordVisible,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          isPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: Colors.grey,
                        ),
                        onPressed: () => setModalState(
                          () => isPasswordVisible = !isPasswordVisible,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bisukan Peringatan Kebocoran'),
                      Switch(
                        value: isMuted,
                        onChanged: (val) => setModalState(() => isMuted = val),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (platformController.text.isNotEmpty &&
                            passwordController.text.isNotEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                '⏳ Sedang mengecek keamanan & menyimpan...',
                              ),
                            ),
                          );

                          bool statusBocor = false;
                          final passTeks = passwordController.text.trim();

                          try {
                            var bytes = utf8.encode(passTeks);
                            var hashString = sha1
                                .convert(bytes)
                                .toString()
                                .toUpperCase();
                            var prefix = hashString.substring(0, 5);
                            var suffix = hashString.substring(5);

                            var response = await http.get(
                              Uri.parse(
                                'https://api.pwnedpasswords.com/range/$prefix',
                              ),
                            );
                            if (response.statusCode == 200 &&
                                response.body.contains(suffix)) {
                              statusBocor = true;
                            }

                            final user = FirebaseAuth.instance.currentUser;
                            await FirebaseFirestore.instance
                                .collection('passwords')
                                .add({
                                  'platform': platformController.text.trim(),
                                  'username': usernameController.text.trim(),
                                  'password': EncryptionService.kunciSandi(
                                    passwordController.text.trim(),
                                  ),
                                  'isCompromised': statusBocor,
                                  'isMuted': isMuted,
                                  'userId': user?.uid,
                                });

                            if (context.mounted) {
                              Navigator.pop(context);
                              Provider.of<PasswordProvider>(
                                context,
                                listen: false,
                              ).fetchPasswords();

                              if (statusBocor && !isMuted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      '⚠️ Disimpan, tapi sandi ini BOCOR!',
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('✅ Sandi aman & tersimpan!'),
                                  ),
                                );
                              }
                            }
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                      ),
                      child: const Text(
                        'Simpan Data',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // FUNGSI POP-UP EDIT DATA
  void _tampilkanPopUpEdit(PasswordModel item) {
    final platformController = TextEditingController(text: item.platform);
    final usernameController = TextEditingController(text: item.username);
    final passwordController = TextEditingController(text: item.password);
    bool isPasswordVisible = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Edit Data Sandi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: platformController,
                    decoration: const InputDecoration(
                      labelText: 'Platform',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: usernameController,
                    decoration: const InputDecoration(
                      labelText: 'Email / Username',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passwordController,
                    obscureText: !isPasswordVisible,
                    decoration: InputDecoration(
                      labelText: 'Password Baru',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          isPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: Colors.grey,
                        ),
                        onPressed: () => setModalState(
                          () => isPasswordVisible = !isPasswordVisible,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (platformController.text.isNotEmpty &&
                            passwordController.text.isNotEmpty &&
                            item.id != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('⏳ Menyimpan perubahan...'),
                            ),
                          );

                          bool statusBocor = item.isCompromised;
                          final passTeks = passwordController.text.trim();

                          if (passTeks != item.password) {
                            try {
                              var bytes = utf8.encode(passTeks);
                              var hashString = sha1
                                  .convert(bytes)
                                  .toString()
                                  .toUpperCase();
                              var prefix = hashString.substring(0, 5);
                              var suffix = hashString.substring(5);

                              var response = await http.get(
                                Uri.parse(
                                  'https://api.pwnedpasswords.com/range/$prefix',
                                ),
                              );
                              if (response.statusCode == 200 &&
                                  response.body.contains(suffix)) {
                                statusBocor = true;
                              } else {
                                statusBocor = false;
                              }
                            } catch (e) {
                              debugPrint('Gagal cek api saat edit: $e');
                            }
                          }

                          await FirebaseFirestore.instance
                              .collection('passwords')
                              .doc(item.id)
                              .update({
                                'platform': platformController.text.trim(),
                                'username': usernameController.text.trim(),
                                'password': EncryptionService.kunciSandi(
                                  passwordController.text.trim(),
                                ),
                                'isCompromised': statusBocor,
                              });

                          if (context.mounted) {
                            Navigator.pop(context);
                            Provider.of<PasswordProvider>(
                              context,
                              listen: false,
                            ).fetchPasswords();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('✅ Data berhasil diperbarui!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orangeAccent,
                      ),
                      child: const Text(
                        'Simpan Perubahan',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _tampilkanPopUpNotifikasi(PasswordModel item) {
    final hariController = TextEditingController();
    bool isNotifMati = item.isMuted;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Pengingat: ${item.platform}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isNotifMati) ...[
                    const Text(
                      'Ingatkan saya untuk mengganti kata sandi ini dalam:',
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: hariController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Jumlah Hari',
                        border: OutlineInputBorder(),
                        suffixText: 'Hari',
                      ),
                    ),
                  ] else ...[
                    const Text(
                      '🔕 Notifikasi saat ini sedang dimatikan.',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Nyalakan kembali untuk mengatur jadwal pengingat.',
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    setDialogState(() {
                      isNotifMati = !isNotifMati;
                    });

                    if (item.id != null) {
                      await FirebaseFirestore.instance
                          .collection('passwords')
                          .doc(item.id)
                          .update({'isMuted': isNotifMati});

                      if (context.mounted) {
                        Provider.of<PasswordProvider>(
                          context,
                          listen: false,
                        ).fetchPasswords();
                      }
                    }
                  },
                  child: Text(
                    isNotifMati ? 'Nyalakan Notif' : 'Matikan Notif',
                    style: TextStyle(
                      color: isNotifMati ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                if (!isNotifMati)
                  ElevatedButton(
                    onPressed: () async {
                      if (hariController.text.isNotEmpty) {
                        int waktuTunggu =
                            int.tryParse(hariController.text) ?? 1;

                        Navigator.pop(context);

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Sistem diatur! Notif akan muncul dalam $waktuTunggu Hari.',
                            ),
                            backgroundColor: Colors.blueAccent,
                          ),
                        );

                        Future.delayed(Duration(seconds: waktuTunggu), () async {
                          await FCMService.kirimNotifikasiPengingat(
                         '⏰ Waktunya Ganti Sandi!',
                          'Sandi ${item.platform} Anda sudah usang. Segera ganti untuk menjaga keamanan!',
                         );
                        });
                      }
                    },
                    child: const Text('Simpan Pengingat'),
                  ),
              ],
            );
          },
        );
      },
    );
  }


  void _tampilkanKonfirmasiHapus(PasswordModel item, PasswordProvider provider) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red),
              SizedBox(width: 10),
              Text('Hapus Sandi?'),
            ],
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus data sandi untuk ${item.platform}? '
            'Data yang dihapus tidak dapat dikembalikan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); 
                
                if (item.id != null) {
                  provider.deletePassword(item.id!); 
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('✅ Data sandi ${item.platform} berhasil dihapus.'),
                      backgroundColor: Colors.red[700],
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text(
                'Hapus',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Brankas Sandi'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        actions: [
         
          IconButton(
            icon: const Icon(
              Icons.policy,
              color: Colors.blueAccent,
              size: 28,
            ), 
            tooltip: 'Scan Keamanan',
            onPressed: () async {
              final listSandi = Provider.of<PasswordProvider>(
                context,
                listen: false,
              ).passwords;
              if (listSandi.isEmpty) return;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ), 
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Text('Memindai ${listSandi.length} sandi...'),
                      ),
                    ],
                  ),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: Colors.blueGrey[800],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  margin: const EdgeInsets.only(
                    bottom: 20,
                    left: 16,
                    right: 16,
                  ),
                  duration: Duration(seconds: listSandi.length * 2),
                ),
              );

              int jumlahBocor = 0;
              for (var item in listSandi) {
                var bytes = utf8.encode(item.password);
                var hashString = sha1.convert(bytes).toString().toUpperCase();
                var prefix = hashString.substring(0, 5);
                var suffix = hashString.substring(5);

                try {
                  var response = await http.get(
                    Uri.parse('https://api.pwnedpasswords.com/range/$prefix'),
                  );
                  if (response.statusCode == 200 &&
                      response.body.contains(suffix)) {
                    jumlahBocor++;
                    if (!item.isCompromised && item.id != null) {
                      await FirebaseFirestore.instance
                          .collection('passwords')
                          .doc(item.id)
                          .update({'isCompromised': true});
                    }
                  }
                } catch (e) {
                  debugPrint('Gagal: $e');
                }
                await Future.delayed(const Duration(seconds: 2));
              }

              if (context.mounted) {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                Provider.of<PasswordProvider>(
                  context,
                  listen: false,
                ).fetchPasswords();

                if (jumlahBocor > 0) {
                  NotifService.tampilkanNotif(
                    '⚠️ Hasil Scan Manual!',
                    'Ditemukan $jumlahBocor sandi yang bocor!',
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.white),
                          SizedBox(width: 10),
                          Text('Semua sandi AMAN!'),
                        ],
                      ),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      margin: const EdgeInsets.only(
                        bottom: 20,
                        left: 16,
                        right: 16,
                      ),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),

      body: Consumer<PasswordProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading)
            return const Center(child: CircularProgressIndicator());

          final listPassword = provider.passwords;
          if (listPassword.isEmpty)
            return const Center(
              child: Text('Belum ada data sandi yang tersimpan.'),
            );

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: listPassword.length,
            itemBuilder: (context, index) {
              final item = listPassword[index];
              final isVisible = _visiblePasswordIds.contains(item.id);

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: item.isCompromised
                        ? Colors.red[100]
                        : Colors.blue[100],
                    child: Icon(
                      item.isCompromised
                          ? Icons.warning_amber_rounded
                          : Icons.lock,
                      color: item.isCompromised ? Colors.red : Colors.blue,
                    ),
                  ),
                  title: Text(
                    item.platform,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(item.username),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isVisible ? item.password : '••••••••••••',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                letterSpacing: isVisible ? 0 : 2,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              isVisible
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              size: 20,
                              color: Colors.grey,
                            ),
                            onPressed: () {
                              setState(() {
                                if (isVisible) {
                                  _visiblePasswordIds.remove(item.id);
                                } else {
                                  if (item.id != null)
                                    _visiblePasswordIds.add(item.id!);
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _tampilkanPopUpEdit(item);
                      } else if (value == 'notif') {
                        _tampilkanPopUpNotifikasi(item);
                      } else if (value == 'hapus') {
                        // DI SINI KITA PANGGIL DIALOG KONFIRMASI YANG BARU:
                        _tampilkanKonfirmasiHapus(item, provider);
                      }
                    },
                    itemBuilder: (BuildContext context) => [
                      // MENU EDIT DATA
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit,
                              size: 20,
                              color: Colors.orangeAccent,
                            ),
                            SizedBox(width: 8),
                            Text('Edit Data'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'notif',
                        child: Row(
                          children: [
                            Icon(Icons.notifications_active, size: 20),
                            SizedBox(width: 8),
                            Text('Set Pengingat'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'hapus',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 20, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Hapus', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: _tampilkanPopUpForm,
        backgroundColor: Colors.blueAccent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}