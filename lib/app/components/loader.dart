import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'message_view.dart';

/// Loads a value once and remembers whether that worked.
class Loader<T extends Object> {
  Loader(this._fetch);

  final Future<T> Function() _fetch;
  final value = Rxn<T>();
  final failed = false.obs;
  var _run = 0;

  Future<void> load() async {
    final run = ++_run;
    failed.value = false;
    try {
      final result = await _fetch();
      if (run == _run) value.value = result;
    } catch (e) {
      debugPrint('Loading $T failed: $e');
      if (run == _run) failed.value = true;
    }
  }
}

/// Shows a [Loader]: a spinner, an error with a retry button, or its value.
class LoaderView<T extends Object> extends StatelessWidget {
  const LoaderView({
    super.key,
    required this.loader,
    required this.builder,
    this.error,
    this.loading = const LoadingView(),
  });

  final Loader<T> loader;
  final Widget Function(T value) builder;

  /// Replaces the full-size error message where there is little room.
  final Widget? error;

  /// Shown until the value arrives.
  final Widget loading;

  @override
  Widget build(BuildContext context) => Obx(() {
    final value = loader.value.value;
    if (loader.failed.value && value == null) {
      return error ?? MessageView.error(onRetry: loader.load);
    }
    if (value == null) return loading;
    return builder(value);
  });
}

/// The same for a stream. It subscribes once, not on every rebuild.
class StreamView<T extends Object> extends StatefulWidget {
  const StreamView({super.key, required this.create, required this.builder});

  final Stream<T> Function() create;
  final Widget Function(T value) builder;

  @override
  State<StreamView<T>> createState() => _StreamViewState<T>();
}

class _StreamViewState<T extends Object> extends State<StreamView<T>> {
  late Stream<T> _stream = widget.create();

  @override
  Widget build(BuildContext context) => StreamBuilder<T>(
    stream: _stream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        debugPrint('Stream of $T failed: ${snapshot.error}');
        return MessageView.error(
          onRetry: () => setState(() => _stream = widget.create()),
        );
      }
      final data = snapshot.data;
      return data == null ? const LoadingView() : widget.builder(data);
    },
  );
}
