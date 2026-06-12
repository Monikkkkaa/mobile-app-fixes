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
    final inviterName = uri.queryParameters['inviter_name'];
    final isInviteLink = inviterName != null;

    final Widget home = isInviteLink
        ? InvitationScreen(
            inviterName: inviterName,
            inviterInitials: uri.queryParameters['inviter_initials'] ?? 'AP',
            familyName: uri.queryParameters['family_name'] ?? 'Family',
          )
        : const SignInScreen();

    return MaterialApp(
      title: 'Hundred Plus',
      debugShowCheckedModeBanner: false,
      home: home,
    );
  }
}
