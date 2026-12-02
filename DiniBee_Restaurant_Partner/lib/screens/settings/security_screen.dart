import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../widgets/ui_components.dart';
import '../../widgets/owner_navigation.dart';

class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailPageScaffold(
      onRootSelected: (index) {},
      currentIndex: 0,
      body: PageFrame(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(
              title: 'Security',
              subtitle: 'Manage your login sessions and verification',
              showBack: true,
            ),
            const EmptySpace(24),
            
            // 2-Step Verification Section
            const Text(
              'Two-Step Verification',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const EmptySpace(8),
            SurfaceCard(
              child: Row(
                children: [
                  const Icon(Icons.verified_user_outlined, color: AppColors.body),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Status: Off', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        Text('Add an extra layer of security to your account.', style: TextStyle(fontSize: 10, color: AppColors.body)),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      showAppMessage(context, 'Two-step verification is not currently supported.');
                    },
                    child: const Text('Enable', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            const EmptySpace(24),

            // Active Sessions Section
            const Text(
              'Active Sessions',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const EmptySpace(8),
            const SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('These devices are currently signed in to your account. Revoking access will sign them out immediately.', style: TextStyle(fontSize: 10, color: AppColors.body)),
                  EmptySpace(12),
                  Row(
                    children: [
                      Icon(Icons.smartphone_outlined, color: AppColors.primary),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Current Device', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink)),
                            Text('App Dashboard', style: TextStyle(fontSize: 10, color: AppColors.body)),
                          ],
                        ),
                      ),
                      StatusPill(label: 'Active', color: AppColors.success, background: AppColors.successSoft),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
