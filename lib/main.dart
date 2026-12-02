import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/app_theme.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'screens/auth/auth_gate.dart';
import 'services/order_service.dart';
import 'services/product_service.dart';
import 'services/service_request_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const WaterPurifierApp());
}

/// Root widget configuring [AppTheme] (`ThemeMode.system`) and app-wide providers.
class WaterPurifierApp extends StatelessWidget {
  const WaterPurifierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider<CartProvider>(
          create: (_) => CartProvider(),
        ),
        Provider<ProductService>(
          create: (_) => ProductService(),
        ),
        Provider<OrderService>(
          create: (_) => OrderService(),
        ),
        Provider<ServiceRequestService>(
          create: (_) => ServiceRequestService(),
        ),
      ],
      child: MaterialApp(
        title: 'PureFlow Water',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: const AuthGate(),
      ),
    );
  }
}
