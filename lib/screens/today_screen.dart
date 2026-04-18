// lib/screens/today_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../widgets/task_tile.dart';
import '../widgets/stat_card.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<TaskProvider>(
          builder: (_, tasks, __) {
            final stats = tasks.stats;
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: AppColors.subtleLight,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('EEEE, MMM d').format(DateTime.now()),
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Stats row
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                            child: StatCard(
                                label: 'Today',
                                value: '${stats['today']}',
                                color: AppColors.primary,
                                icon: Icons.today)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: StatCard(
                                label: 'Overdue',
                                value: '${stats['overdue']}',
                                color: AppColors.danger,
                                icon: Icons.warning_amber_rounded)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: StatCard(
                                label: 'Open',
                                value: '${stats['open']}',
                                color: AppColors.accent,
                                icon: Icons.pending_actions)),
                      ],
                    ),
                  ),
                ),

                // Overdue section
                if (tasks.overdue.isNotEmpty) ...[
                  _sectionHeader(
                      context, '⚠ Overdue', tasks.overdue.length, AppColors.danger),
                  SliverList.builder(
                    itemCount: tasks.overdue.length,
                    itemBuilder: (_, i) => TaskTile(task: tasks.overdue[i]),
                  ),
                ],

                // Today section
                _sectionHeader(
                    context, 'Today', tasks.today.length, AppColors.primary),
                if (tasks.today.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: _EmptyHint(
                          message:
                              'No tasks due today. Use the assistant to add one quickly.'),
                    ),
                  )
                else
                  SliverList.builder(
                    itemCount: tasks.today.length,
                    itemBuilder: (_, i) => TaskTile(task: tasks.today[i]),
                  ),

                // Pending email replies
                if (tasks.pendingEmails.isNotEmpty) ...[
                  _sectionHeader(context, '✉ Emails to reply',
                      tasks.pendingEmails.length, AppColors.accent),
                  SliverList.builder(
                    itemCount: tasks.pendingEmails.length,
                    itemBuilder: (_, i) =>
                        TaskTile(task: tasks.pendingEmails[i]),
                  ),
                ],

                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _sectionHeader(
      BuildContext context, String title, int count, Color color) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      sliver: SliverToBoxAdapter(
        child: Row(
          children: [
            Text(title,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('$count',
                  style: TextStyle(
                      fontSize: 12,
                      color: color,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }
}

class _EmptyHint extends StatelessWidget {
  final String message;
  const _EmptyHint({required this.message});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          const Icon(Icons.celebration_outlined, color: AppColors.success),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}
