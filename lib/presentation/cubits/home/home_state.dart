part of 'home_cubit.dart';

enum HomeStatus { loading, success, empty, error }

enum DoctorSort {
  nameAsc('Name (A-Z)'),
  nameDesc('Name (Z-A)'),
  distance('Nearest first');

  const DoctorSort(this.label);
  final String label;
}

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.loading,
    this.data,
    this.query = '',
    this.serviceId,
    this.sort = DoctorSort.distance,
    this.visibleDoctors = const [],
    this.errorMessage,
    this.isRefreshing = false,
  });

  final HomeStatus status;
  final HomeOverview? data;
  final String query;

  /// Selected health service used as filter; `null` means "all".
  final String? serviceId;
  final DoctorSort sort;

  /// Doctors after search + filter + sort have been applied.
  final List<Doctor> visibleDoctors;
  final String? errorMessage;

  /// A background reload (pull-to-refresh) is running while data is shown.
  final bool isRefreshing;

  List<Doctor> get allDoctors => data?.doctors ?? const [];

  bool get hasActiveFilters => query.trim().isNotEmpty || serviceId != null;

  HealthService? get selectedService => serviceId == null
      ? null
      : data?.healthServices.where((s) => s.id == serviceId).firstOrNull;

  HomeState copyWith({
    HomeStatus? status,
    HomeOverview? data,
    String? query,
    String? Function()? serviceId,
    DoctorSort? sort,
    List<Doctor>? visibleDoctors,
    String? Function()? errorMessage,
    bool? isRefreshing,
  }) {
    return HomeState(
      status: status ?? this.status,
      data: data ?? this.data,
      query: query ?? this.query,
      serviceId: serviceId != null ? serviceId() : this.serviceId,
      sort: sort ?? this.sort,
      visibleDoctors: visibleDoctors ?? this.visibleDoctors,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [
    status,
    data,
    query,
    serviceId,
    sort,
    visibleDoctors,
    errorMessage,
    isRefreshing,
  ];
}
