import 'dart:convert';

import 'package:http/http.dart' as http;

class VinCheckResult {
  const VinCheckResult({
    required this.isValid,
    required this.message,
    this.make,
    this.model,
    this.year,
    this.details = const {},
    this.usedOnlineDecode = false,
  });

  final bool isValid;
  final String message;
  final String? make;
  final String? model;
  final int? year;
  final Map<String, String> details;
  final bool usedOnlineDecode;
}

class VinService {
  VinService._();

  static const Map<String, int> _vinTransliteration = {
    'A': 1,
    'B': 2,
    'C': 3,
    'D': 4,
    'E': 5,
    'F': 6,
    'G': 7,
    'H': 8,
    'J': 1,
    'K': 2,
    'L': 3,
    'M': 4,
    'N': 5,
    'P': 7,
    'R': 9,
    'S': 2,
    'T': 3,
    'U': 4,
    'V': 5,
    'W': 6,
    'X': 7,
    'Y': 8,
    'Z': 9,
  };

  static const List<int> _vinWeights = [
    8,
    7,
    6,
    5,
    4,
    3,
    2,
    10,
    0,
    9,
    8,
    7,
    6,
    5,
    4,
    3,
    2,
  ];

  static bool isFormatValid(String vin) {
    final normalized = vin.trim().toUpperCase();
    if (normalized.length != 17 || normalized.contains(RegExp(r'[IOQ]'))) {
      return false;
    }

    var sum = 0;
    for (var i = 0; i < normalized.length; i++) {
      final char = normalized[i];
      final weight = _vinWeights[i];
      final digit = int.tryParse(char);
      final value = digit ?? _vinTransliteration[char];
      if (value == null) {
        return false;
      }
      sum += value * weight;
    }

    final remainder = sum % 11;
    final expectedCheckDigit = remainder == 10 ? 'X' : remainder.toString();
    return normalized[8] == expectedCheckDigit;
  }

  static Future<VinCheckResult> checkVin(String vin) async {
    final normalized = vin.trim().toUpperCase();
    if (!isFormatValid(normalized)) {
      return const VinCheckResult(
        isValid: false,
        message: 'VIN format is invalid. Use a 17-character VIN without I, O, or Q.',
      );
    }

    try {
      final uri = Uri.parse(
        'https://vpic.nhtsa.dot.gov/api/vehicles/decodevinvaluesextended/$normalized?format=json',
      );
      final response = await http.get(uri);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final results = decoded['Results'];
        if (results is List && results.isNotEmpty) {
          final first = results.first;
          if (first is Map<String, dynamic>) {
            final make = _field(first, 'Make');
            final model = _field(first, 'Model');
            final yearText = _field(first, 'Model Year');
            final year = int.tryParse(yearText);
            final errorCode = _field(first, 'Error Code');
            final hasMeaningfulDecode = [make, model, yearText].any((value) => value.isNotEmpty);
            final isClearlyInvalid = errorCode == '1' || errorCode == '4' || errorCode == '6' || errorCode == '7';

            if (hasMeaningfulDecode && !isClearlyInvalid) {
              final details = <String>[];
              if (year != null) details.add(year.toString());
              if (make.isNotEmpty) details.add(make);
              if (model.isNotEmpty) details.add(model);

              final decodedDetails = <String, String>{};
              for (final entry in <String, String>{
                'Make': make,
                'Model': model,
                'Model Year': yearText,
                'Trim': _field(first, 'Trim'),
                'Body Class': _field(first, 'Body Class'),
                'Fuel Type Primary': _field(first, 'Fuel Type - Primary'),
                'Drive Type': _field(first, 'Drive Type'),
                'Transmission Style': _field(first, 'Transmission Style'),
                'Engine Model': _field(first, 'Engine Model'),
                'Engine Configuration': _field(first, 'Engine Configuration'),
                'Engine Number of Cylinders': _field(first, 'Engine Number of Cylinders'),
                'Doors': _field(first, 'Doors'),
                'Series': _field(first, 'Series'),
                'Vehicle Type': _field(first, 'Vehicle Type'),
              }.entries) {
                if (entry.value.isNotEmpty) {
                  decodedDetails[entry.key] = entry.value;
                }
              }

              return VinCheckResult(
                isValid: true,
                message: details.isEmpty
                    ? 'VIN verified through online decode.'
                    : 'VIN verified: ${details.join(' • ')}',
                make: make.isEmpty ? null : make,
                model: model.isEmpty ? null : model,
                year: year,
                details: decodedDetails,
                usedOnlineDecode: true,
              );
            }
          }
        }
      }
    } catch (_) {
      // Ignore and fall back to checksum validation below.
    }

    return const VinCheckResult(
      isValid: true,
      message: 'VIN format looks valid. Online decode unavailable, so checksum validation passed.',
    );
  }

  static String _field(Map<String, dynamic> data, String key) {
    return (data[key]?.toString() ?? '').trim();
  }
}
