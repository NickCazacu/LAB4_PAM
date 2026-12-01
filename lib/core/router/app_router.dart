import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/book_appointment.dart';
import '../../domain/usecases/get_doctor_details.dart';
import '../../presentation/cubits/appointment/appointment_details_cubit.dart';
import '../../presentation/screens/appointment_details_screen.dart';
import '../../presentation/screens/main_shell.dart';

abstract final class AppRoutes {
  static const home = '/';

  /// Argument: the doctor id (String).
  static const doctorDetails = '/doctor-details';
}

abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.home:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const MainShell(),
        );
      case AppRoutes.doctorDetails:
        final doctorId = settings.arguments as String;
        return MaterialPageRoute(
          settings: settings,
          builder: (context) => BlocProvider(
            create: (_) => AppointmentDetailsCubit(
              doctorId: doctorId,
              getDoctorDetails: context.read<GetDoctorDetails>(),
              bookAppointment: context.read<BookAppointment>(),
            )..load(),
            child: const AppointmentDetailsScreen(),
          ),
        );
      default:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => Scaffold(
            appBar: AppBar(),
            body: Center(child: Text('No route defined for ${settings.name}')),
          ),
        );
    }
  }
}
