import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kiddo_app/core/providers/adaptive_provider.dart';

class MascotSuggestionBanner extends ConsumerWidget {
  final VoidCallback? onActionTap;

  const MascotSuggestionBanner({super.key, this.onActionTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(adaptiveProgressProvider);

    return progressAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (err, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Card(
          color: const Color(0xFFFEF2F2),
          child: ListTile(
            leading: const Text('🐘', style: TextStyle(fontSize: 24)),
            title: const Text(
              'Adaptive Coach Offline',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            subtitle: Text(
              err.toString().replaceFirst('Exception: ', ''),
              style: const TextStyle(fontSize: 12),
            ),
            trailing: TextButton(
              onPressed: () => ref.invalidate(adaptiveProgressProvider),
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
      data: (data) {
        if (data == null) return const SizedBox.shrink();

        final topRec =
            data.recommendations.isNotEmpty ? data.recommendations.first : null;
        final title = topRec != null
            ? 'Recommended: ${topRec.topicName}'
            : 'AI Adaptive Practice';
        final message = topRec != null
            ? '${topRec.subjectCode} • ${topRec.masteryLabel} (${topRec.recommendedDifficulty}) — Overall Score: ${data.overallScore.toStringAsFixed(0)}'
            : 'Overall Adaptive Score: ${data.overallScore.toStringAsFixed(0)}. Start a session to unlock personalized topic recommendations.';

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () {
              if (onActionTap != null) {
                onActionTap!();
              } else if (topRec != null) {
                context.push(
                  '/adaptive',
                  extra: {
                    'subjectCode': topRec.subjectCode,
                    'topicCode': topRec.topicCode,
                  },
                );
              } else {
                context.push('/adaptive');
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE0F2FE), Color(0xFFF0FDF4)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF38BDF8), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0284C7).withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 48,
                    width: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(6),
                    child: Image.asset(
                      'assets/images/kido_character.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Text('🐘', style: TextStyle(fontSize: 24)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF0369A1),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0284C7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'AI ADAPTIVE',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          message,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF334155),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
