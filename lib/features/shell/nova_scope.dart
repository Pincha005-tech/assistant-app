import 'package:flutter/widgets.dart';

import 'nova_store.dart';

class NovaScope extends InheritedNotifier<NovaStore> {
  const NovaScope({
    super.key,
    required NovaStore store,
    required super.child,
  }) : super(notifier: store);

  static NovaStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<NovaScope>();
    assert(scope != null, 'NovaScope is missing');
    return scope!.notifier!;
  }

  static NovaStore read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<NovaScope>();
    assert(scope != null, 'NovaScope is missing');
    return scope!.notifier!;
  }
}
