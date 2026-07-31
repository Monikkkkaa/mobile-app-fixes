import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/services/auth_service.dart';
import 'core/services/wearables_service.dart';
import 'screens/dashboard_screen.dart';
import 'screens/invitation_screen.dart';
import 'screens/sign_in_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  // Restore + eagerly validate / refresh the persisted session.
  // Returns true only when a live, usable token is available.
  final hasSession = await AuthService.instance.restoreSession();

  // If a valid session exists, pre-fetch the profile so currentUser is
  // populated before any screen tries to read it.
  if (hasSession) {
    try {
      await AuthService.instance.getProfile();
    } catch (_) {
      // Profile fetch failed (e.g. network offline). We still proceed;
      // individual screens will retry via ensureAccessToken().
    }
  }

  await WearablesService.instance.initializeBackgroundWorker();
  runApp(MyApp(hasSession: hasSession));
}

class MyApp extends StatelessWidget {
  final bool hasSession;
  const MyApp({super.key, required this.hasSession});

  @override
  Widget build(BuildContext context) {
    final uri = Uri.base;
    final params = uri.queryParameters;

    // Invitation deep-link takes priority over any existing session.
    final token = params['token'];
    final isInviteLink = token != null && token.isNotEmpty;

    Widget home;
    if (isInviteLink) {
      home = InvitationScreen(
        name: params['name'] ?? '',
        invitedBy: params['invited_by'] ?? 'Admin',
        familyName: params['family_name'] ?? 'Family',
        expires: params['expires'],
        token: token,
      );
    } else if (hasSession) {
      // Valid session — skip sign-in and go straight to the dashboard.
      home = DashboardScreen(
        userName: AuthService.instance.userName,
      );
    } else {
      home = const SignInScreen();
    }

    return MaterialApp(
      title: 'Hundred Plus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'RobotoLocal'),
      home: home,
    );
  }
}
