import 'package:flutter/material.dart';

import '../../../core/app_routes.dart';
import '../../../widgets/server_config_dialog.dart';
import 'widgets/welcome_panel.dart';

class WelcomeLandingScreen extends StatelessWidget {
  const WelcomeLandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isCompact = media.size.width < 400;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 8.0, right: 12.0),
                child: IconButton(
                  icon: const Icon(Icons.dns_outlined, color: Colors.black54),
                  tooltip: 'Server Configuration',
                  onPressed: () => showServerConfigDialog(context),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 12.0 : 24.0,
                    vertical: 8.0,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: WelcomePanel(
                      onLoginTap: () {
                        Navigator.of(context).pushNamed(AppRoutes.login);
                      },
                      onRegisterTap: () {
                        Navigator.of(context).pushNamed(AppRoutes.onboarding);
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
