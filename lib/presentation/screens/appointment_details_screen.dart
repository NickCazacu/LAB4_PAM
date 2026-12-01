import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/entities.dart';
import '../cubits/appointment/appointment_details_cubit.dart';
import '../cubits/favorites/favorites_cubit.dart';
import '../cubits/home/home_cubit.dart';
import '../utils/formatters.dart';
import '../widgets/contact_action_button.dart';
import '../widgets/favorite_button.dart';
import '../widgets/network_avatar.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_header.dart';
import '../widgets/slot_selector.dart';
import '../widgets/state_views.dart';

/// Details + booking page of one doctor, loaded from `GET /feed/details`.
class AppointmentDetailsScreen extends StatelessWidget {
  const AppointmentDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AppointmentDetailsCubit, AppointmentDetailsState>(
      listenWhen: (prev, curr) => prev.bookingStatus != curr.bookingStatus,
      listener: _onBookingChanged,
      builder: (context, state) {
        final cubit = context.read<AppointmentDetailsCubit>();
        final details = state.details;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Appointment'),
            actions: [
              BlocBuilder<FavoritesCubit, FavoritesState>(
                builder: (context, favorites) => FavoriteButton(
                  isFavorite: favorites.contains(cubit.doctorId),
                  onPressed: () =>
                      context.read<FavoritesCubit>().toggle(cubit.doctorId),
                ),
              ),
            ],
          ),
          body: switch (state.status) {
            DetailsStatus.loading => const LoadingView(
              message: 'Loading doctor details...',
            ),
            DetailsStatus.error => ErrorView(
              message: state.errorMessage ?? 'Unknown error',
              onRetry: cubit.load,
            ),
            DetailsStatus.success => RefreshIndicator(
              onRefresh: cubit.load,
              child: _DetailsContent(state: state, details: details!),
            ),
          },
          bottomNavigationBar: details == null
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: PrimaryButton(
                    label: 'Book an Appointment',
                    isLoading: state.bookingStatus == BookingStatus.inProgress,
                    onPressed: state.canBook ? cubit.book : null,
                  ),
                ),
        );
      },
    );
  }

  void _onBookingChanged(BuildContext context, AppointmentDetailsState state) {
    switch (state.bookingStatus) {
      case BookingStatus.success:
        final appointment = state.bookedAppointment!;
        // The Home card shows the next appointment: reload the Home data.
        context.read<HomeCubit>().loadData();
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(
              Icons.check_circle_rounded,
              color: AppColors.primary,
              size: 48,
            ),
            title: const Text('Appointment booked'),
            content: Text(
              'Your appointment with ${appointment.doctor.name} is set for '
              '${Formatters.longDate(appointment.date)} at '
              '${appointment.startTime}.',
              textAlign: TextAlign.center,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      case BookingStatus.failure:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Booking failed: ${state.errorMessage ?? 'unknown error'}',
              ),
            ),
          );
      case BookingStatus.idle:
      case BookingStatus.inProgress:
        break;
    }
  }
}

class _DetailsContent extends StatelessWidget {
  const _DetailsContent({required this.state, required this.details});

  final AppointmentDetailsState state;
  final DoctorDetails details;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AppointmentDetailsCubit>();
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        _DoctorProfileCard(details: details),
        const SizedBox(height: 16),
        _PaymentTile(fee: details.fee),
        const SizedBox(height: 24),
        const SectionHeader(title: 'Details'),
        const SizedBox(height: 8),
        Text(details.description, style: textTheme.bodyMedium),
        const SizedBox(height: 24),
        SlotSelector(
          title: 'Working Hours',
          slots: details.workingHours,
          selectedId: state.selectedTimeId,
          onSelected: cubit.selectTime,
          isEnabled: (slot) => state.isTimeAvailable(slot.id),
        ),
        const SizedBox(height: 24),
        SlotSelector(
          title: 'Date',
          slots: details.dates,
          selectedId: state.selectedDateId,
          onSelected: cubit.selectDate,
          isEnabled: (slot) => details.firstFreeTime(slot.id) != null,
        ),
        if (state.selectedDateId != null && state.selectedTimeId == null) ...[
          const SizedBox(height: 12),
          const Text(
            'No free hours left on this day. Please choose another date.',
            style: TextStyle(color: AppColors.coral),
          ),
        ],
      ],
    );
  }
}

class _DoctorProfileCard extends StatelessWidget {
  const _DoctorProfileCard({required this.details});

  final DoctorDetails details;

  @override
  Widget build(BuildContext context) {
    final doctor = details.doctor;
    final contact = details.contact;

    void notify(String text) => ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Hero(
            tag: 'doctor-avatar-${doctor.id}',
            child: NetworkAvatar(
              url: doctor.avatarUrl,
              fallbackText: doctor.name,
              size: 120,
              borderRadius: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            doctor.name,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            [
              doctor.specialty,
              details.clinic,
            ].where((s) => s.isNotEmpty).join(' · '),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (doctor.distanceLabel.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              doctor.distanceLabel,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 16,
            children: [
              if (contact.message)
                ContactActionButton(
                  icon: Icons.chat_bubble_outline_rounded,
                  tooltip: 'Message',
                  onPressed: () =>
                      notify('Opening chat with ${doctor.name}...'),
                ),
              if (contact.call)
                ContactActionButton(
                  icon: Icons.call_outlined,
                  tooltip: 'Call',
                  onPressed: () => notify('Calling ${doctor.name}...'),
                ),
              if (contact.videoCall)
                ContactActionButton(
                  icon: Icons.videocam_outlined,
                  tooltip: 'Video call',
                  onPressed: () =>
                      notify('Starting video call with ${doctor.name}...'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.fee});

  final Money fee;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.payments_outlined, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Payment',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Text(
            Formatters.money(fee),
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
