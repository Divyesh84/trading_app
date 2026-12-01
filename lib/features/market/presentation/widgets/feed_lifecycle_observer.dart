import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/market/presentation/bloc/market_feed_cubit.dart';

/// Pauses the market feed while the app is in the background and resumes
/// it on return (unless the user had paused it themselves).
class FeedLifecycleObserver extends StatefulWidget {
  const FeedLifecycleObserver({super.key, required this.child});

  final Widget child;

  @override
  State<FeedLifecycleObserver> createState() => _FeedLifecycleObserverState();
}

class _FeedLifecycleObserverState extends State<FeedLifecycleObserver> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final feed = context.read<MarketFeedCubit>();
    if (state == AppLifecycleState.paused) {
      feed.pauseForBackground();
    } else if (state == AppLifecycleState.resumed) {
      feed.resumeFromBackground();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
