import 'package:flutter/material.dart';
import 'package:echoread/models/user.dart';

class ProgressCard extends StatelessWidget {
  final User user;

  const ProgressCard({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.trending_up,
                  color: theme.colorScheme.onTertiary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Progress',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onTertiaryContainer,
                      ),
                    ),
                    if (user.subscriptionStatus == SubscriptionStatus.trial) ...[
                      Text(
                        _getTrialText(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onTertiaryContainer.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (user.subscriptionStatus == SubscriptionStatus.trial)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'TRIAL',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Stats row - simplified to only show Books Read and Day Streak
          Row(
            children: [
              // Books read
              Expanded(
                child: _StatItem(
                  icon: Icons.library_books,
                  label: 'Books Read',
                  value: user.totalSummariesRead.toString(),
                  color: theme.colorScheme.primary,
                ),
              ),
              
              Container(
                width: 1,
                height: 40,
                color: theme.colorScheme.onTertiaryContainer.withValues(alpha: 0.2),
              ),
              
              // Current streak
              Expanded(
                child: _StatItem(
                  icon: Icons.local_fire_department,
                  label: 'Day Streak',
                  value: user.currentStreak.toString(),
                  color: Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }



  String _getTrialText() {
    if (user.trialEndDate == null) return 'Free Trial';
    
    final daysLeft = user.trialEndDate!.difference(DateTime.now()).inDays;
    if (daysLeft <= 0) {
      return 'Trial Expired';
    } else if (daysLeft == 1) {
      return '1 day left in trial';
    } else {
      return '$daysLeft days left in trial';
    }
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Column(
      children: [
        Icon(
          icon,
          color: color,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onTertiaryContainer,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onTertiaryContainer.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}