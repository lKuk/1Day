import 'package:flutter/material.dart';

import '../models/person.dart';

/// Идеи подарков одного человека. Возвращает изменённый список при выходе.
class GiftsScreen extends StatefulWidget {
  final String name;
  final List<Gift> gifts;
  const GiftsScreen({super.key, required this.name, required this.gifts});

  @override
  State<GiftsScreen> createState() => _GiftsScreenState();
}

class _GiftsScreenState extends State<GiftsScreen> {
  late final List<Gift> _gifts = List.of(widget.gifts);
  final _newGift = TextEditingController();

  @override
  void dispose() {
    _newGift.dispose();
    super.dispose();
  }

  void _add() {
    final t = _newGift.text.trim();
    if (t.isEmpty) return;
    setState(() => _gifts.add(Gift(t)));
    _newGift.clear();
  }

  void _close() {
    // Вписанная, но не добавленная «+» идея не теряется.
    final pending = _newGift.text.trim();
    if (pending.isNotEmpty) _gifts.add(Gift(pending));
    Navigator.pop(context, _gifts);
  }

  Widget _tile(ThemeData theme, int i) {
    final g = _gifts[i];
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 4, right: 4),
      leading: Checkbox(
        value: g.given,
        onChanged: (_) => setState(() => _gifts[i] = g.toggled(DateTime.now())),
      ),
      title: Text(
        g.title,
        style: g.given
            ? TextStyle(
                decoration: TextDecoration.lineThrough,
                color: theme.colorScheme.onSurfaceVariant)
            : null,
      ),
      subtitle: g.given ? Text('подарено в ${g.givenYear}') : null,
      trailing: IconButton(
        tooltip: 'Удалить идею',
        icon: const Icon(Icons.close, size: 20),
        onPressed: () => setState(() => _gifts.removeAt(i)),
      ),
      onTap: () => setState(() => _gifts[i] = g.toggled(DateTime.now())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = [
      for (var i = 0; i < _gifts.length; i++)
        if (!_gifts[i].given) i,
    ];
    final given = [
      for (var i = 0; i < _gifts.length; i++)
        if (_gifts[i].given) i,
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.onPrimaryContainer,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Идеи подарков'),
              Text(widget.name,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  if (_gifts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 80),
                      child: Text(
                        'Пока нет идей.\nДобавьте первую внизу.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  for (final i in active) _tile(theme, i),
                  // Подаренные свёрнуты в конце, чтобы не мешали.
                  if (given.isNotEmpty)
                    ExpansionTile(
                      title: Text('Подаренные (${given.length})'),
                      shape: const Border(),
                      children: [for (final i in given) _tile(theme, i)],
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: TextField(
                  controller: _newGift,
                  autofocus: _gifts.isEmpty,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: 'Добавить идею подарка',
                    prefixIcon: const Icon(Icons.card_giftcard),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: 'Добавить',
                      icon: const Icon(Icons.add),
                      onPressed: _add,
                    ),
                  ),
                  onSubmitted: (_) => _add(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
