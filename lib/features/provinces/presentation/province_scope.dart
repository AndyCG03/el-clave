import 'package:flutter/widgets.dart';

import 'controllers/province_controller.dart';

/// Expone el [ProvinceController] a través del árbol de widgets.
class ProvinceScope extends InheritedNotifier<ProvinceController> {
  const ProvinceScope({
    super.key,
    required ProvinceController controller,
    required super.child,
  }) : super(notifier: controller);

  static ProvinceController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<ProvinceScope>();
    assert(scope != null, 'No se encontró ProvinceScope en el contexto.');
    return scope!.notifier!;
  }
}
