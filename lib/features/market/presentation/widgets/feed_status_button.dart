import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/features/settings/presentation/feed_settings_sheet.dart';

/// App-bar action that shows whether prices are live and opens the debug
/// feed settings.
class FeedStatusButton extends StatelessWidget {
  const FeedStatusButton({super.key});

  @override
  Widget build(BuildContext context) {
    final isLive = AppScope.of(context).quotes.isLive;
    final colors = MarketColors.of(context);
    return ValueListenableBuilder<bool>(
      valueListenable: isLive,
      builder: (context, live, _) => Tooltip(
        message: 'Feed settings',
        child: TextButton.icon(
          onPressed: () => showFeedSettingsSheet(context),
          icon: Icon(Icons.circle, size: 10, color: live ? colors.gain : colors.neutral),
          label: Text(live ? 'LIVE' : 'PAUSED'),
        ),
      ),
    );
  }
}
