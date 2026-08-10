import 'dart:convert';

class CryptoHelper {
  static String encryptRC4(String input, String key) {
    final List<int> S = List<int>.generate(256, (i) => i);
    final List<int> keyBytes = utf8.encode(key);
    int j = 0;

    for (int i = 0; i < 256; i++) {
      j = (j + S[i] + keyBytes[i % keyBytes.length]) % 256;
      final temp = S[i];
      S[i] = S[j];
      S[j] = temp;
    }

    int i = 0;
    j = 0;
    final List<int> inputBytes = utf8.encode(input);
    final List<int> outputBytes = List<int>.filled(inputBytes.length, 0);

    for (int k = 0; k < inputBytes.length; k++) {
      i = (i + 1) % 256;
      j = (j + S[i]) % 256;
      final temp = S[i];
      S[i] = S[j];
      S[j] = temp;
      final t = (S[i] + S[j]) % 256;
      outputBytes[k] = inputBytes[k] ^ S[t];
    }

    return base64Encode(outputBytes);
  }

  static String decryptRC4(String base64Input, String key) {
    final List<int> S = List<int>.generate(256, (i) => i);
    final List<int> keyBytes = utf8.encode(key);
    int j = 0;

    for (int i = 0; i < 256; i++) {
      j = (j + S[i] + keyBytes[i % keyBytes.length]) % 256;
      final temp = S[i];
      S[i] = S[j];
      S[j] = temp;
    }

    int i = 0;
    j = 0;
    final List<int> inputBytes = base64Decode(base64Input);
    final List<int> outputBytes = List<int>.filled(inputBytes.length, 0);

    for (int k = 0; k < inputBytes.length; k++) {
      i = (i + 1) % 256;
      j = (j + S[i]) % 256;
      final temp = S[i];
      S[i] = S[j];
      S[j] = temp;
      final t = (S[i] + S[j]) % 256;
      outputBytes[k] = inputBytes[k] ^ S[t];
    }

    return utf8.decode(outputBytes);
  }

  static String generateTOTPCode(String secret) {
    final timeWindow = DateTime.now().millisecondsSinceEpoch ~/ 30000;
    final hash = (timeWindow.hashCode ^ secret.hashCode).abs();
    final code = hash % 1000000;
    return code.toString().padLeft(6, '0');
  }
}
