import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/app_services.dart';
import 'features/settings/licenses.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  ensureBundledLicensesRegistered();
  runApp(NexartCookApp(servicesFuture: AppServices.create()));
}
