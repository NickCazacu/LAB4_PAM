import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/router/app_router.dart';
import '../cubits/favorites/favorites_cubit.dart';
import '../cubits/home/home_cubit.dart';
import '../widgets/doctor_card.dart';
import '../widgets/state_views.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favorite Doctors')),
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, home) {
          if (home.status == HomeStatus.error) {
            return ErrorView(
              message: home.errorMessage ?? 'Unknown error',
              onRetry: () => context.read<HomeCubit>().loadData(),
            );
          }
          if (home.data == null) return const LoadingView();

          return BlocBuilder<FavoritesCubit, FavoritesState>(
            builder: (context, favorites) {
              final doctors = home.allDoctors
                  .where((d) => favorites.contains(d.id))
                  .toList();

              if (doctors.isEmpty) {
                return const EmptyView(
                  icon: Icons.favorite_border_rounded,
                  title: 'No favorites yet',
                  message: 'Tap the heart on a doctor card to save it here.',
                );
              }

              return RefreshIndicator(
                onRefresh: () => context.read<HomeCubit>().loadData(),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  itemCount: doctors.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final doctor = doctors[index];
                    return DoctorCard(
                      doctor: doctor,
                      isFavorite: true,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.doctorDetails,
                        arguments: doctor.id,
                      ),
                      onFavoritePressed: () {
                        final cubit = context.read<FavoritesCubit>()
                          ..toggle(doctor.id);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                '${doctor.name} removed from favorites',
                              ),
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () => cubit.toggle(doctor.id),
                              ),
                            ),
                          );
                      },
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
