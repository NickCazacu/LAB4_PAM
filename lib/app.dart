import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'presentation/cubits/favorites/favorites_cubit.dart';
import 'presentation/cubits/home/home_cubit.dart';

class MedicalApp extends StatefulWidget {
  const MedicalApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<MedicalApp> createState() => _MedicalAppState();
}

class _MedicalAppState extends State<MedicalApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    final deps = widget.dependencies;
    // Use cases are exposed to the widget tree; screens never see
    // repositories or the HTTP client.
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: deps.getDoctorDetails),
        RepositoryProvider.value(value: deps.bookAppointment),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => HomeCubit(deps.getHomeOverview)..loadData(),
          ),
          BlocProvider(create: (_) => FavoritesCubit(deps.setFavorite)),
        ],
        child: MultiBlocListener(
          listeners: [
            // Favorites come from the `isFavorite` field of each doctor.
            BlocListener<HomeCubit, HomeState>(
              listenWhen: (prev, curr) =>
                  prev.data != curr.data && curr.data != null,
              listener: (context, state) =>
                  context.read<FavoritesCubit>().syncFrom(state.allDoctors),
            ),
            // A failed save is reported wherever the user is.
            BlocListener<FavoritesCubit, FavoritesState>(
              listenWhen: (prev, curr) => prev.errorCount != curr.errorCount,
              listener: (context, state) => _messengerKey.currentState
                ?..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(state.errorMessage!))),
            ),
          ],
          child: MaterialApp(
            title: 'MediCare',
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: _messengerKey,
            theme: AppTheme.light,
            initialRoute: AppRoutes.home,
            onGenerateRoute: AppRouter.onGenerateRoute,
          ),
        ),
      ),
    );
  }
}
