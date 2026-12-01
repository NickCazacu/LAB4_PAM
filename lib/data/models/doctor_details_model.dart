import '../../domain/entities/entities.dart';
import 'json_reader.dart';

/// DTO for the response of `GET /feed/details` (the booking screen).
///
/// ```json
/// {"title": "Appointment",
///  "doctor": {"name": "Dr.Upul", "clinic": "Denteeth", "avatarUrl": "...",
///             "actions": {"message": true, "call": true, "videoCall": true}},
///  "payment": {"label": "Payment", "amount": 120.0, "currency": "USD"},
///  "details": {"title": "Details", "description": "..."},
///  "workingHours": {"slots": [{"id": "10am", "label": "10.00 AM",
///                              "selected": false}, ...]},
///  "date": {"slots": [{"id": "sun-4", "label": "Sun 4", "selected": true}]},
///  "actions": {"bookAppointment": {"label": "...", "enabled": true}}}
/// ```
class DoctorDetailsModel {
  const DoctorDetailsModel({
    required this.doctorName,
    required this.clinic,
    required this.avatarUrl,
    required this.contact,
    required this.feeAmount,
    required this.feeCurrency,
    required this.description,
    required this.workingHours,
    required this.dates,
  });

  final String doctorName;
  final String clinic;
  final String avatarUrl;
  final Map<String, bool> contact;
  final double feeAmount;
  final String feeCurrency;
  final String description;
  final List<SlotModel> workingHours;
  final List<SlotModel> dates;

  factory DoctorDetailsModel.fromJson(Map<String, dynamic> json) {
    final doctor = json.object('doctor');
    final actions =
        doctor.optional<Map<String, dynamic>>('actions') ?? const {};
    final payment = json.optional<Map<String, dynamic>>('payment') ?? const {};
    final details = json.optional<Map<String, dynamic>>('details') ?? const {};
    List<SlotModel> slots(String key) =>
        (json.optional<Map<String, dynamic>>(key) ?? const {}).list(
          'slots',
          SlotModel.fromJson,
        );

    return DoctorDetailsModel(
      doctorName: doctor.string('name'),
      clinic: doctor.string('clinic'),
      avatarUrl: doctor.string('avatarUrl'),
      contact: {
        for (final key in const ['message', 'call', 'videoCall'])
          key: actions.optional<bool>(key) ?? false,
      },
      feeAmount: payment.optional<num>('amount')?.toDouble() ?? 0,
      feeCurrency: payment.string('currency', 'USD'),
      description: details.string('description'),
      workingHours: slots('workingHours'),
      dates: slots('date'),
    );
  }

  Map<String, dynamic> toJson() => {
    'doctor': {
      'name': doctorName,
      'clinic': clinic,
      'avatarUrl': avatarUrl,
      'actions': contact,
    },
    'payment': {'amount': feeAmount, 'currency': feeCurrency},
    'details': {'description': description},
    'workingHours': {
      'slots': [for (final s in workingHours) s.toJson()],
    },
    'date': {
      'slots': [for (final s in dates) s.toJson()],
    },
  };

  /// The doctor described by the response itself; used when the details are
  /// opened for a doctor that is not in the feed.
  Doctor doctorEntity(String id) => Doctor(
    id: id,
    name: doctorName,
    specialty: '',
    address: '',
    distanceMeters: 0,
    avatarUrl: avatarUrl,
  );

  /// The API returns the same details for every doctor, so the screen shows
  /// the [doctor] that was tapped together with these details.
  DoctorDetails toEntity({
    required Doctor doctor,
    Set<String> bookedSlots = const {},
  }) => DoctorDetails(
    doctor: doctor,
    clinic: clinic,
    description: description,
    fee: Money(amount: feeAmount, currency: feeCurrency),
    contact: ContactOptions(
      message: contact['message']!,
      call: contact['call']!,
      videoCall: contact['videoCall']!,
    ),
    workingHours: [for (final s in workingHours) s.toEntity()],
    dates: [for (final s in dates) s.toEntity()],
    bookedSlots: bookedSlots,
    defaultTimeId: workingHours.where((s) => s.selected).firstOrNull?.id,
    defaultDateId: dates.where((s) => s.selected).firstOrNull?.id,
  );
}

/// One selectable hour or day: `{"id": "11am", "label": "11.00 AM",
/// "selected": true}`.
class SlotModel {
  const SlotModel({
    required this.id,
    required this.label,
    this.selected = false,
  });

  final String id;
  final String label;
  final bool selected;

  factory SlotModel.fromJson(Map<String, dynamic> json) => SlotModel(
    id: json.require<String>('id'),
    label: json.string('label'),
    selected: json.optional<bool>('selected') ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'selected': selected,
  };

  Slot toEntity() => Slot(id: id, label: label);
}
