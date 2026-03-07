class PlatformCatalog {
  static const List<String> supportedPlatforms = [
    'Shopee PayLater',
    'Shopee Pinjam',
    'GoPay Later',
    'GoPay Pinjam',
    'Kredivo',
    'Akulaku',
    'Lainnya',
  ];

  static Map<String, double> defaultRates() {
    return {for (final platform in supportedPlatforms) platform: 0};
  }

  static Map<String, double> normalizeRates(Map<String, double> rates) {
    final normalized = defaultRates();
    for (final entry in rates.entries) {
      if (normalized.containsKey(entry.key)) {
        normalized[entry.key] = entry.value;
      }
    }
    return normalized;
  }

  static String formatRate(double rate) {
    final normalized = rate
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'\.0+$'), '');
    final trimmed = normalized.replaceFirst(RegExp(r'(\.\d*?)0+$'), r'$1');
    final localized = trimmed.replaceAll('.', ',');
    return '$localized%';
  }
}
