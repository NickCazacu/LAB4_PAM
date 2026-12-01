import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/entities.dart';
import '../cubits/favorites/favorites_cubit.dart';
import '../cubits/home/home_cubit.dart';
import '../widgets/app_search_field.dart';
import '../widgets/appointment_card.dart';
import '../widgets/doctor_card.dart';
import '../widgets/health_service_tile.dart';
import '../widgets/home_header.dart';
import '../widgets/section_header.dart';
import '../widgets/sort_button.dart';
import '../widgets/state_views.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    context.read<HomeCubit>().clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      // A failed pull-to-refresh keeps the old data and shows a SnackBar.
      child: BlocConsumer<HomeCubit, HomeState>(
        listenWhen: (prev, curr) =>
            curr.data != null &&
            curr.status != HomeStatus.error &&
            curr.errorMessage != null &&
            prev.errorMessage != curr.errorMessage,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!))),
        builder: (context, state) {
          if (state.status == HomeStatus.error) {
            return ErrorView(
              message: state.errorMessage ?? 'Unknown error',
              onRetry: () => context.read<HomeCubit>().loadData(),
            );
          }
          final data = state.data;
          if (state.status == HomeStatus.loading || data == null) {
            return const LoadingView(message: 'Loading your health data...');
          }
          return RefreshIndicator(
            onRefresh: () => context.read<HomeCubit>().loadData(),
            child: _HomeContent(
              state: state,
              data: data,
              searchController: _searchController,
              onClearFilters: _clearFilters,
            ),
          );
        },
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this.state,
    required this.data,
    required this.searchController,
    required this.onClearFilters,
  });

  final HomeState state;
  final HomeOverview data;
  final TextEditingController searchController;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HomeCubit>();
    final appointment = data.upcomingAppointment;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          sliver: SliverList.list(
            children: [
              HomeHeader(
                user: data.user,
                hasUnreadNotifications: data.user.hasUnreadNotifications,
                onNotificationsPressed: () => _showSnack(
                  context,
                  data.user.hasUnreadNotifications
                      ? 'You have unread notifications'
                      : 'No new notifications',
                ),
              ),
              const SizedBox(height: 20),
              AppSearchField(
                controller: searchController,
                hint: 'Search something',
                onChanged: cubit.searchChanged,
              ),
              if (appointment != null) ...[
                const SizedBox(height: 24),
                const SectionHeader(title: 'Appointment'),
                const SizedBox(height: 12),
                AppointmentCard(
                  appointment: appointment,
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.doctorDetails,
                    arguments: appointment.doctor.id,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const SectionHeader(title: 'Health Services'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final service in data.healthServices)
                    HealthServiceTile(
                      service: service,
                      selected: service.id == state.serviceId,
                      onTap: () => cubit.selectService(service.id),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              SectionHeader(
                title: 'Nearby Doctors',
                trailing: SortButton(
                  value: state.sort,
                  onChanged: cubit.changeSort,
                ),
              ),
              if (state.hasActiveFilters)
                _ActiveFiltersBar(
                  state: state,
                  onClear: onClearFilters,
                  onRemoveService: () => cubit.selectService(null),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
        if (state.status == HomeStatus.empty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyView(
              title: state.allDoctors.isEmpty
                  ? 'No doctors available'
                  : 'No doctors found',
              message: state.allDoctors.isEmpty
                  ? 'There are no doctors near you right now.'
                  : 'Try another search term or remove the filters.',
              actionLabel: state.hasActiveFilters ? 'Clear filters' : null,
              onAction: state.hasActiveFilters ? onClearFilters : null,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: BlocBuilder<FavoritesCubit, FavoritesState>(
              builder: (context, favorites) => SliverList.separated(
                itemCount: state.visibleDoctors.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final doctor = state.visibleDoctors[index];
                  return DoctorCard(
                    doctor: doctor,
                    isFavorite: favorites.contains(doctor.id),
                    onFavoritePressed: () =>
                        context.read<FavoritesCubit>().toggle(doctor.id),
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.doctorDetails,
                      arguments: doctor.id,
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  static void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ActiveFiltersBar extends StatelessWidget {
  const _ActiveFiltersBar({
    required this.state,
    required this.onClear,
    required this.onRemoveService,
  });

  final HomeState state;
  final VoidCallback onClear;
  final VoidCallback onRemoveService;

  @override
  Widget build(BuildContext context) {
    final service = state.selectedService;
    final count = state.visibleDoctors.length;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Text(
            '$count result${count == 1 ? '' : 's'}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(width: 8),
          if (service != null)
            InputChip(
              label: Text(service.name),
              onDeleted: onRemoveService,
              visualDensity: VisualDensity.compact,
              backgroundColor: AppColors.primaryLight,
              side: BorderSide.none,
              labelStyle: const TextStyle(color: AppColors.primary),
              deleteIconColor: AppColors.primary,
            ),
          const Spacer(),
          TextButton(onPressed: onClear, child: const Text('Clear all')),
        ],
      ),
    );
  }
}
