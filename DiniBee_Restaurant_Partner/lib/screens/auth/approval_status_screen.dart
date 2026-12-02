import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_routes.dart';
import '../../core/app_theme.dart';
import '../../core/business_service.dart';
import '../../features/session/state/owner_session_provider.dart';
import '../../widgets/ui_components.dart';

class ApprovalStatusScreen extends StatelessWidget {
  const ApprovalStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OwnerSessionProvider>();
    final rejected = session.approvalStatus == ApprovalStatus.rejected;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SurfaceCard(
                padding: const EdgeInsets.all(26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIconBadge(
                      icon: rejected
                          ? Icons.cancel_outlined
                          : Icons.hourglass_top_rounded,
                      color: rejected ? AppColors.danger : AppColors.warning,
                      size: 62,
                      iconSize: 30,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      rejected ? 'Application Rejected' : 'Approval Pending',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      rejected
                          ? 'Your application was not approved. Contact DiniBee support for the review details.'
                          : 'Your restaurant application is still being reviewed. Dashboard access will be available after admin approval.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.body, height: 1.45),
                    ),
                    const SizedBox(height: 22),
                    PrimaryButton(
                      label: 'Check Approval Status',
                      icon: Icons.refresh_rounded,
                      onPressed: () async {
                        final provider = context.read<OwnerSessionProvider>();
                        await provider.restore();
                        if (!context.mounted) return;
                        if (provider.isApproved) {
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            AppRoutes.dashboard,
                            (route) => false,
                          );
                        } else {
                          showAppMessage(
                            context,
                            'Application status: Still pending admin approval.',
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await context.read<OwnerSessionProvider>().logout();
                        if (!context.mounted) return;
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          AppRoutes.welcome,
                          (route) => false,
                        );
                      },
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Back to Login'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
