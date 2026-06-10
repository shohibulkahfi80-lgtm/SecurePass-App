import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'notif_service.dart'; 


Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("📩 Notif Masuk Saat Aplikasi Ditutup: ${message.messageId}");
}

class FCMService {
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  static Future<void> init() async {

    await _fcm.requestPermission(alert: true, badge: true, sound: true);


    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);


    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('📩 Sinyal FCM Masuk Saat Aplikasi Dibuka!');
      

      if (message.notification != null) {
        NotifService.tampilkanNotif(
          message.notification!.title ?? '⏰ Pengingat',
          message.notification!.body ?? '',
        );
      }
    });
  }


  static Future<void> kirimNotifikasiPengingat(String judul, String isi) async {
    try {
      String? tokenHp = await _fcm.getToken();
      if (tokenHp == null) return;

    
      final jsonString = await rootBundle.loadString('assets/service_account.json');
      final accountCredentials = ServiceAccountCredentials.fromJson(jsonString);

 
      final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
      final authClient = await clientViaServiceAccount(accountCredentials, scopes);


      final projectId = accountCredentials.projectId;
      final endpoint = 'https://fcm.googleapis.com/v1/projects/$projectId/messages:send';


      final payload = {
        'message': {
          'token': tokenHp,
          'notification': {
            'title': judul,
            'body': isi,
          }
        }
      };


      final response = await authClient.post(
        Uri.parse(endpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        debugPrint("✅ Berhasil menembak FCM!");
      } else {
        debugPrint("❌ Gagal FCM: ${response.body}");
      }
      
      authClient.close();
    } catch (e) {
      debugPrint("Error FCM: $e");
    }
  }
}