import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kiddo_app/core/models/adaptive_models.dart';
import 'package:kiddo_app/core/providers/auth_provider.dart';
import 'package:kiddo_app/core/services/adaptive_service.dart';

final adaptiveServiceProvider = Provider<AdaptiveService>((ref) {
  return AdaptiveService();
});

final adaptiveSubjectsProvider =
    FutureProvider.autoDispose<List<AdaptiveSubject>>((ref) async {
  final auth = ref.watch(authProvider);
  if (auth.status != AuthStatus.authenticated) {
    return const [];
  }
  return ref.read(adaptiveServiceProvider).getSubjects();
});

final adaptiveProgressProvider =
    FutureProvider.autoDispose<AdaptiveProgressData?>((ref) async {
  final auth = ref.watch(authProvider);
  if (auth.status != AuthStatus.authenticated) {
    return null;
  }
  return ref.read(adaptiveServiceProvider).getProgress();
});
