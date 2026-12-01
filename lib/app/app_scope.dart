import 'package:flutter/widgets.dart';

import 'package:trading_app/app/app_services.dart';

/// Makes [AppServices] available to the whole widget tree.
///
/// Services are created once and never replaced, so lookups don't register
/// a rebuild dependency. Widgets subscribe to exactly the listenable they
/// need (a single symbol's quote, the portfolio, ...) and nothing else.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found above this widget');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => !identical(services, oldWidget.services);
}
