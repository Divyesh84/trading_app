import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/features/market/presentation/bloc/market_feed_cubit.dart';
import 'package:trading_app/features/market/presentation/bloc/quotes_bloc.dart';

/// Provides the app-wide blocs above the `MaterialApp`, so every route,
/// sheet and dialog can reach them. Each is built by the injector and
/// closed when this widget is removed.
class AppBlocProvider extends StatelessWidget {
  const AppBlocProvider({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Created up front (not lazily) so prices are followed from the
        // first frame.
        BlocProvider<QuotesBloc>(
          lazy: false,
          create: (_) => getIt<QuotesBloc>()..add(const WatchQuotesEvent()),
        ),
        BlocProvider<MarketFeedCubit>(
          lazy: false,
          create: (_) => getIt<MarketFeedCubit>(),
        ),
      ],
      child: child,
    );
  }
}
