

import 'package:tubes/services/encryption_service.dart';

class PasswordModel {
  String? id; 
  String platform; 
  String username; 
  String password; 
  bool isCompromised; 
  bool isMuted; 

  PasswordModel({
    this.id,
    required this.platform,
    required this.username,
    required this.password,
    this.isCompromised = false,
    this.isMuted = false, 
  });

  Map<String, dynamic> toMap() {
    return {
      'platform': platform,
      'username': username,
      'password': password,
      'isCompromised': isCompromised,
      'isMuted': isMuted, 
    };
  }

factory PasswordModel.fromMap(Map<String, dynamic> map, String documentId) {
    return PasswordModel(
      id: documentId,
      platform: map['platform'] ?? '',
      username: map['username'] ?? '',
      
      // PASTIKAN ADA BUKA KUNCI DI SINI
      password: EncryptionService.bukaKunci(map['password'] ?? ''), 
      
      isCompromised: map['isCompromised'] ?? false,
      isMuted: map['isMuted'] ?? false, 
    );
  }
}