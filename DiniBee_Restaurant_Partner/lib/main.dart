import 'package:flutter/material.dart';

import 'app.dart';
import 'core/network/api_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.loadSavedBaseUrl();
  runApp(const RestaurantOwnerApp());
}
