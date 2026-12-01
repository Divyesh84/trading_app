import 'package:material_ui/material_ui.dart';

/// A compact inline error or warning shown next to the thing it is about,
/// rather than in a transient snackbar the user might miss.
class InlineMessage extends StatelessWidget {
  const InlineMessage.error(this.message, {super.key}) : _isError = true;

  const InlineMessage.info(this.message, {super.key}) : _isError = false;

  final String message;
  final bool _isError;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = _isError ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    final background = _isError ? scheme.errorContainer : scheme.secondaryContainer;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              _isError ? Icons.error_outline : Icons.info_outline,
              size: 20,
              color: foreground,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
