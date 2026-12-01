import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/presentation/bloc/market_feed_cubit.dart';
import 'package:trading_app/features/settings/presentation/widgets/feed_settings_sheet.dart';

/// Compact "● LIVE" pill for app bars: shows whether prices are flowing and
/// opens the debug feed settings. Has its own surface so it reads on any
/// app-bar colour (including the coloured order-window header).
class FeedStatusButton extends StatelessWidget {
  const FeedStatusButton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = MarketColors.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: BlocSelector<MarketFeedCubit, FeedStatus, bool>(
          selector: (status) => status.isRunning,
          builder: (context, live) => Tooltip(
            message: 'Feed settings',
            child: Material(
              color: theme.colorScheme.surface,
              shape: StadiumBorder(side: BorderSide(color: theme.colorScheme.outlineVariant)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => showFeedSettingsSheet(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: live ? colors.gain : colors.neutral,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        live ? 'LIVE' : 'PAUSED',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
