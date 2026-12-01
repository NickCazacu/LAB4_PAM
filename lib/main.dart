import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MedicalApp(dependencies: AppDependencies.remote()));
}
