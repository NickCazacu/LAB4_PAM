import 'package:equatable/equatable.dart';

class Doctor extends Equatable {
  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.address,
    required this.distanceMeters,
    required this.avatarUrl,
    this.serviceId,
    this.isFavorite = false,
  });

  final String id;
  final String name;
  final String specialty;

  /// Links the doctor to a [HealthService] id (e.g. "tooth"), used for filtering.
  final String? serviceId;
  final String address;
  final int distanceMeters;
  final String avatarUrl;
  final bool isFavorite;

  /// Text shown on the card, e.g. "950 Sigrid Port - 753M from you".
  /// Empty when the location of the doctor is unknown.
  String get distanceLabel =>
      address.isEmpty ? '' : '$address - ${distanceMeters}M from you';

  Doctor copyWith({bool? isFavorite}) => Doctor(
    id: id,
    name: name,
    specialty: specialty,
    serviceId: serviceId,
    address: address,
    distanceMeters: distanceMeters,
    avatarUrl: avatarUrl,
    isFavorite: isFavorite ?? this.isFavorite,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    specialty,
    serviceId,
    address,
    distanceMeters,
    avatarUrl,
    isFavorite,
  ];
}
