import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/result.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/usecases/book_appointment.dart';
import '../../../domain/usecases/get_doctor_details.dart';

part 'appointment_details_state.dart';

class AppointmentDetailsCubit extends Cubit<AppointmentDetailsState> {
  AppointmentDetailsCubit({
    required this.doctorId,
    required this._getDoctorDetails,
    required this._bookAppointment,
  }) : super(const AppointmentDetailsState());

  final String doctorId;
  final GetDoctorDetails _getDoctorDetails;
  final BookAppointment _bookAppointment;

  /// Loads the details (GET /feed/details).
  Future<void> load() async {
    emit(
      state.copyWith(status: DetailsStatus.loading, errorMessage: () => null),
    );
    final result = await _getDoctorDetails(doctorId);
    if (isClosed) return;

    switch (result) {
      case Ok(value: final details):
        // Pre-select the day/hour suggested by the API when they are still
        // free, otherwise the first day that has a free hour.
        final suggestedDate = details.defaultDateId;
        final dateId =
            (suggestedDate != null &&
                details.firstFreeTime(suggestedDate) != null)
            ? suggestedDate
            : details.dates
                      .where((d) => details.firstFreeTime(d.id) != null)
                      .firstOrNull
                      ?.id ??
                  details.dates.firstOrNull?.id;
        final suggestedTime = details.defaultTimeId;
        final timeId = dateId == null
            ? null
            : (suggestedTime != null &&
                  details.isAvailable(dateId: dateId, timeId: suggestedTime))
            ? suggestedTime
            : details.firstFreeTime(dateId);
        emit(
          state.copyWith(
            status: DetailsStatus.success,
            details: details,
            selectedDateId: () => dateId,
            selectedTimeId: () => timeId,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            status: DetailsStatus.error,
            errorMessage: () => failure.message,
          ),
        );
    }
  }

  void selectTime(String timeId) {
    if (!state.isTimeAvailable(timeId)) return;
    emit(
      state.copyWith(
        selectedTimeId: () => timeId,
        bookingStatus: BookingStatus.idle,
      ),
    );
  }

  /// Changing the day keeps the hour if it is free on that day,
  /// otherwise moves to the first free hour.
  void selectDate(String dateId) {
    final details = state.details;
    if (details == null) return;
    final currentTime = state.selectedTimeId;
    final keepTime =
        currentTime != null &&
        details.isAvailable(dateId: dateId, timeId: currentTime);
    emit(
      state.copyWith(
        selectedDateId: () => dateId,
        selectedTimeId: () =>
            keepTime ? currentTime : details.firstFreeTime(dateId),
        bookingStatus: BookingStatus.idle,
      ),
    );
  }

  /// Books the selected slot.
  Future<void> book() async {
    if (!state.canBook) return;
    final details = state.details!;
    final dateId = state.selectedDateId!;
    final timeId = state.selectedTimeId!;

    emit(state.copyWith(bookingStatus: BookingStatus.inProgress));
    final result = await _bookAppointment(
      details: details,
      dateId: dateId,
      timeId: timeId,
    );
    if (isClosed) return;

    switch (result) {
      case Ok(value: final appointment):
        _markBooked(
          details,
          dateId,
          timeId,
          bookingStatus: BookingStatus.success,
          bookedAppointment: appointment,
        );
      case Err(:final failure)
          when failure is ServerFailure && failure.isConflict:
        // Someone else took the slot: mark it as taken locally.
        _markBooked(
          details,
          dateId,
          timeId,
          bookingStatus: BookingStatus.failure,
          errorMessage: failure.message,
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            bookingStatus: BookingStatus.failure,
            errorMessage: () => failure.message,
          ),
        );
    }
  }

  void _markBooked(
    DoctorDetails details,
    String dateId,
    String timeId, {
    required BookingStatus bookingStatus,
    Appointment? bookedAppointment,
    String? errorMessage,
  }) {
    final updated = details.withBookedSlot(dateId, timeId);
    emit(
      state.copyWith(
        details: updated,
        selectedTimeId: () => updated.firstFreeTime(dateId),
        bookingStatus: bookingStatus,
        bookedAppointment: () => bookedAppointment,
        errorMessage: () => errorMessage,
      ),
    );
  }
}
