import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/components.dart';

final _libraryProvider = FutureProvider.family<void, Future<void> Function()>(
  (ref, load) => load(),
  retry: (_, _) => null,
);

/// Shares one download across routes that use the same deferred library.
class DeferredPage extends ConsumerWidget {
  const DeferredPage(this.load, this.page, {super.key});

  final Future<void> Function() load;
  final Widget Function() page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = _libraryProvider(load);
    return AsyncPanel<void>(
      value: ref.watch(library),
      onRetry: () => ref.invalidate(library),
      builder: (_) => page(),
    );
  }
}
