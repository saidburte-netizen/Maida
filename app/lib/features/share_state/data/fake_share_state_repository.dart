import 'dart:async';

import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/share_state/domain/share_state_repository.dart';

class FakeShareStateRepository implements ShareStateRepository {
  FakeShareStateRepository({required this.state, List<ShareState>? history})
    : history = history ?? <ShareState>[];

  ShareState state;
  List<ShareState> history;
  Object? error;
  final StreamController<ShareState> _controller =
      StreamController<ShareState>.broadcast();

  @override
  Future<ShareState> getShareState() async {
    if (error != null) {
      final e = error!;
      if (e is Exception || e is Error) throw e;
      throw Exception(e);
    }
    return state;
  }

  @override
  Future<List<ShareState>> getShareHistory({
    required int limit,
    int? beforeVersion,
  }) async {
    if (error != null) {
      final e = error!;
      if (e is Exception || e is Error) throw e;
      throw Exception(e);
    }
    return history.take(limit).toList();
  }

  @override
  Stream<ShareState> watchShareState() => _controller.stream;

  void emit(ShareState next) {
    state = next;
    _controller.add(next);
  }

  Future<void> dispose() => _controller.close();
}
