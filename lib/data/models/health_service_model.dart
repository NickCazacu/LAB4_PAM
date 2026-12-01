import '../../domain/entities/health_service.dart';
import 'json_reader.dart';

/// DTO for one item of `GET /services`.
class HealthServiceModel {
  const HealthServiceModel({
    required this.id,
    required this.name,
    required this.iconUrl,
  });

  final String id;
  final String name;
  final String iconUrl;

  factory HealthServiceModel.fromJson(Map<String, dynamic> json) =>
      HealthServiceModel(
        id: json.require<String>('id'),
        name: json.string('name'),
        iconUrl: json.string('iconUrl'),
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'iconUrl': iconUrl};

  HealthService toEntity() =>
      HealthService(id: id, name: name, iconUrl: iconUrl);
}
