import '../../domain/entities/doctor.dart';
import 'json_reader.dart';

/// DTO for one item of `nearbyDoctors` in `GET /feed`.
///
/// ```json
/// {"id": "doctor-002", "name": "Dr. Sonja Litel",
///  "specialty": "Dental Specialist",
///  "distance": "950 Sigrid Port - 753M from you",
///  "avatarUrl": "...", "isFavorite": false}
/// ```
class DoctorModel {
  const DoctorModel({
    required this.id,
    required this.name,
    required this.specialty,
    required this.distance,
    required this.avatarUrl,
    required this.isFavorite,
  });

  final String id;
  final String name;
  final String specialty;

  /// Raw text, e.g. "950 Sigrid Port - 753M from you".
  final String distance;
  final String avatarUrl;
  final bool isFavorite;

  factory DoctorModel.fromJson(Map<String, dynamic> json) => DoctorModel(
    id: json.require<String>('id'),
    name: json.string('name'),
    specialty: json.string('specialty'),
    distance: json.string('distance'),
    avatarUrl: json.string('avatarUrl'),
    isFavorite: json.optional<bool>('isFavorite') ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'specialty': specialty,
    'distance': distance,
    'avatarUrl': avatarUrl,
    'isFavorite': isFavorite,
  };

  Doctor toEntity() {
    final (address, meters) = parseDistance(distance);
    return Doctor(
      id: id,
      name: name,
      specialty: specialty,
      serviceId: serviceIdForSpecialty(specialty),
      address: address,
      distanceMeters: meters,
      avatarUrl: avatarUrl,
      isFavorite: isFavorite,
    );
  }

  static final _metersPattern = RegExp(r'(\d+)\s*M\b', caseSensitive: false);

  /// "950 Sigrid Port - 753M from you" -> ("950 Sigrid Port", 753).
  /// Text without a distance keeps the whole text as the address and 0 m.
  static (String, int) parseDistance(String text) {
    final separator = text.lastIndexOf(' - ');
    final match = _metersPattern
        .allMatches(separator < 0 ? text : text.substring(separator))
        .lastOrNull;
    if (separator < 0 || match == null) return (text.trim(), 0);
    return (text.substring(0, separator).trim(), int.parse(match.group(1)!));
  }

  /// The API does not link doctors to health services, so the link is
  /// derived from the specialty ("Dental Specialist" -> "tooth"). Used by the
  /// health-service filter on the Home screen.
  static String? serviceIdForSpecialty(String specialty) {
    for (final MapEntry(key: serviceId, value: pattern) in _servicePatterns) {
      if (pattern.hasMatch(specialty)) return serviceId;
    }
    return null;
  }

  static final _servicePatterns = [
    MapEntry(
      'tooth',
      RegExp(r'\b(dent|tooth|teeth|orthodon)', caseSensitive: false),
    ),
    MapEntry(
      'eye',
      RegExp(r'\b(eye|ophthalm|optometr|vision)', caseSensitive: false),
    ),
    MapEntry('lungs', RegExp(r'\b(lung|pulmo|respirat)', caseSensitive: false)),
    MapEntry(
      'ear',
      RegExp(
        r'\b(ears?|ent|otolaryng|audiolog|hearing)\b',
        caseSensitive: false,
      ),
    ),
  ];
}
