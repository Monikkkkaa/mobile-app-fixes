import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/services/auth_service.dart';
import 'core/services/wearables_service.dart';
import 'screens/invitation_screen.dart';
import 'screens/sign_in_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await AuthService.instance.restoreSession();
  await WearablesService.instance.initializeBackgroundWorker();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final uri = Uri.base;
    final params = uri.queryParameters;

    // Detect invitation link by the presence of 'token' parameter
    final token = params['token'];
    final isInviteLink = token != null && token.isNotEmpty;

    final Widget home = isInviteLink
        ? InvitationScreen(
            name: params['name'] ?? '',
            invitedBy: params['invited_by'] ?? 'Admin',
            familyName: params['family_name'] ?? 'Family',
            expires: params['expires'],
            token: token,
          )
        : const SignInScreen();

    return MaterialApp(
      title: 'Hundred Plus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'RobotoLocal'),
      home: home,
    );
  }
}
