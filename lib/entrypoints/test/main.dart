import 'package:material_ui/material_ui.dart';
import 'package:ticboom/app.dart';
import 'package:ticboom/core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const config = AppConfig(
    environment: 'test',
    displayName: 'TicBoom',
    baseUrl: 'http://localhost:8080',
    routerShape: 'root',
  );
  await bootstrapApp(config: config);
}
