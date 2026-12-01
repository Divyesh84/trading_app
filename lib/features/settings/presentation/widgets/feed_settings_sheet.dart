import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/features/market/presentation/bloc/market_feed_cubit.dart';
import 'package:trading_app/features/market/presentation/bloc/quotes_bloc.dart';
import 'package:trading_app/features/settings/presentation/bloc/app_settings_cubit.dart';
import 'package:trading_app/features/settings/presentation/bloc/reset_portfolio_cubit.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';

Future<void> showFeedSettingsSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const FeedSettingsSheet(),
    );

/// Debug controls for the simulated market: pause/resume, tick rate (with
/// a measured rate to prove it), the performance overlay, and an account
/// reset.
class FeedSettingsSheet extends StatefulWidget {
  const FeedSettingsSheet({super.key});

  static const List<double> rates = [0.5, 1, 2, 5, 10, 20, 50];

  @override
  State<FeedSettingsSheet> createState() => _FeedSettingsSheetState();
}

class _FeedSettingsSheetState extends State<FeedSettingsSheet> {
  Timer? _sampler;
  int _lastCount = 0;
  int _measuredPerSecond = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sampler != null) {
      return;
    }
    final quotes = context.read<QuotesBloc>();
    _lastCount = quotes.state.ticksReceived;
    _sampler = Timer.periodic(const Duration(seconds: 1), (_) {
      final count = quotes.state.ticksReceived;
      setState(() {
        _measuredPerSecond = count - _lastCount;
        _lastCount = count;
      });
    });
  }

  @override
  void dispose() {
    _sampler?.cancel();
    super.dispose();
  }

  static String _formatRate(double rate) =>
      rate == rate.roundToDouble() ? rate.toInt().toString() : rate.toString();

  @override
  Widget build(BuildContext context) {
    final feed = context.read<MarketFeedCubit>();
    final status = context.watch<MarketFeedCubit>().state;
    final ticksPerSecondPerStock = status.ticksPerSecondPerStock;
    final theme = Theme.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Market feed (debug)', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Live prices'),
              subtitle: const Text('Pause to simulate a stalled feed. Orders are blocked while paused.'),
              value: status.isRunning,
              onChanged: (value) => value ? feed.start() : feed.stop(),
            ),
            // Only a simulated feed has a rate to change.
            if (ticksPerSecondPerStock != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text('Tick rate per stock', style: theme.textTheme.titleSmall)),
                  Text(
                    'measured $_measuredPerSecond ticks/s',
                    style: theme.textTheme.bodySmall.tabular.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final rate in FeedSettingsSheet.rates)
                    ChoiceChip(
                      label: Text('${_formatRate(rate)}/s'),
                      selected: ticksPerSecondPerStock == rate,
                      onSelected: (_) => feed.setTickRate(rate),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${_formatRate(status.ticksPerSecond ?? 0)} ticks/s across all stocks. '
                '5/s per stock (50/s overall) and above is the stress range.',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
            if (!kIsWeb) ...[
              const SizedBox(height: 8),
              BlocBuilder<AppSettingsCubit, AppSettingsState>(
                builder: (context, settings) => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Performance overlay'),
                  subtitle: const Text('Frame timing graphs for checking jank under load'),
                  value: settings.showPerformanceOverlay,
                  onChanged: (show) {
                    final cubit = context.read<AppSettingsCubit>();
                    show ? cubit.showPerformanceOverlay() : cubit.hidePerformanceOverlay();
                  },
                ),
              ),
            ],
            const Divider(height: 24),
            BlocProvider(
              create: (_) => getIt<ResetPortfolioCubit>(),
              child: const _ResetAccountTile(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Resets the account after asking, and reports how it went.
class _ResetAccountTile extends StatelessWidget {
  const _ResetAccountTile();

  Future<void> _confirmReset(BuildContext context) async {
    final cubit = context.read<ResetPortfolioCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset account?'),
        content: Text(
          'Your wallet goes back to ${MoneyFormat.format(Portfolio.initialCash)} and all '
          'holdings and order history are cleared. Watchlists are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await cubit.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ResetPortfolioCubit, ResetPortfolioState>(
      listener: (context, state) {
        final message = switch (state) {
          ResetPortfolioDone() => 'Account reset',
          ResetPortfolioFailed(:final failure) => 'Could not reset the account. ${failure.message}',
          ResetPortfolioIdle() || ResetPortfolioInProgress() => null,
        };
        if (message != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        }
      },
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.restart_alt),
        title: const Text('Reset account'),
        subtitle: Text(
          'Wallet back to ${MoneyFormat.format(Portfolio.initialCash)}; clears holdings and orders',
        ),
        onTap: () => _confirmReset(context),
      ),
    );
  }
}
