import 'package:encrypt/encrypt.dart' as enc;

class EncryptionService {

  static final _key = enc.Key.fromUtf8('PolindraSIKC2026SuperSecretKey!!'); 
  

  static final _iv = enc.IV.fromUtf8('SIKCPolindra2024'); 
  
  static final _encrypter = enc.Encrypter(enc.AES(_key));

  static String kunciSandi(String teksAsli) {
    if (teksAsli.isEmpty) return teksAsli;
    final encrypted = _encrypter.encrypt(teksAsli, iv: _iv);
    return encrypted.base64;
  }

  static String bukaKunci(String teksEnkripsi) {
    if (teksEnkripsi.isEmpty) return teksEnkripsi;
    try {
      final encrypted = enc.Encrypted.fromBase64(teksEnkripsi);
      return _encrypter.decrypt(encrypted, iv: _iv);
    } catch (e) {
      return 'ErrorDecrypt'; 
    }
  }
}