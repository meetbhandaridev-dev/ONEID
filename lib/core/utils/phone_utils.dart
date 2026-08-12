/// Helper utility to normalize phone numbers to standard format (+91XXXXXXXXXX)
String normalizePhoneNumber(String phone) {
  final clean = phone.replaceAll(RegExp(r'\s+|-|\(|\)'), '');
  if (clean.length >= 10) {
    final last10 = clean.substring(clean.length - 10);
    return '+91$last10';
  }
  return clean;
}
