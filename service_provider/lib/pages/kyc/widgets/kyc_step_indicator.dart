import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class KycStepIndicator extends StatelessWidget {
  final int currentStep; // 1 to 6
  final Function(int)? onStepTap;

  const KycStepIndicator({
    super.key,
    required this.currentStep,
    this.onStepTap,
  });

  static const List<String> stepTitles = [
    'Personal',
    'Documents',
    'Address',
    'Skills',
    'Banking',
    'Review',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentTitle = currentStep >= 1 && currentStep <= stepTitles.length
        ? stepTitles[currentStep - 1]
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step X of 6 header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.lightMint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'STEP $currentStep OF 6',
                      style: const TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    currentTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkForest,
                    ),
                  ),
                ],
              ),
              Text(
                '${((currentStep / 6.0) * 100).toInt()}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Stepper bar dots
          Row(
            children: List.generate(6, (index) {
              final stepNum = index + 1;
              final isCompleted = stepNum < currentStep;
              final isCurrent = stepNum == currentStep;

              return Expanded(
                child: InkWell(
                  onTap: onStepTap != null && stepNum <= currentStep
                      ? () => onStepTap!(stepNum)
                      : null,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    margin: EdgeInsets.only(
                      left: index == 0 ? 0 : 3,
                      right: index == 5 ? 0 : 3,
                    ),
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: isCompleted
                          ? AppColors.softSage
                          : isCurrent
                              ? AppColors.primaryGreen
                              : Colors.grey.shade200,
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
