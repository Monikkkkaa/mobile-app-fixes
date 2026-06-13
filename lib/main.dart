import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/invitation_screen.dart';
import 'screens/sign_in_screen.dart';

Future<void> main() async {
  await dotenv.load(fileName: '.env');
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
      home: home,
    );
  }
}
