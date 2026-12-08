import 'package:flutter/material.dart';

import '../business_sections.dart';
import '../data/business_repository.dart';
import 'business_frame.dart';

typedef BusinessCell = ({String text, int width});

class BusinessRecordList extends StatefulWidget {
  const BusinessRecordList({
    super.key,
    required this.loadPage,
    required this.headers,
    required this.cells,
    required this.open,
    this.emptyMessage = BusinessText.empty,
    this.emptyAction,
  });

  final Future<BusinessPage> Function(int offset) loadPage;
  final List<BusinessCell> headers;
  final List<BusinessCell> Function(BusinessRow) cells;
  final ValueChanged<BusinessRow> open;
  final String emptyMessage;
  final ({String label, VoidCallback run})? emptyAction;

  @override
  State<BusinessRecordList> createState() => _BusinessRecordListState();
}

class _BusinessRecordListState extends State<BusinessRecordList> {
  final _rows = <BusinessRow>[];
  bool _busy = false, _failed = false, _hasMore = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final page = await widget.loadPage(_rows.length);
      if (!mounted) return;
      setState(() {
        _rows.addAll(page.rows);
        _hasMore = page.hasMore;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => BusinessSurface(
    padding: 0,
    child: LayoutBuilder(
      builder: (context, box) {
        final desktop =
            box.maxWidth >= 730 &&
            MediaQuery.textScalerOf(context).scale(14) <= 19;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_rows.isNotEmpty && desktop)
              ColoredBox(
                color: BusinessPalette.mint,
                child: _RecordCells(cells: widget.headers, heading: true),
              ),
            for (final row in _rows) ...[
              InkWell(
                onTap: () => widget.open(row),
                child: desktop
                    ? _RecordCells(cells: widget.cells(row))
                    : _CompactCells(
                        cells: widget.cells(row),
                        headers: widget.headers,
                      ),
              ),
              const Divider(height: 1, color: BusinessPalette.line),
            ],
            if (_busy)
              const LinearProgressIndicator()
            else if (_failed)
              Padding(
                padding: const EdgeInsets.all(16),
                child: BusinessLoadNote(retry: _load),
              )
            else if (_rows.isEmpty)
              Padding(
                padding: const EdgeInsets.all(18),
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    BusinessLoadNote(message: widget.emptyMessage),
                    if (widget.emptyAction case final action?)
                      TextButton(
                        onPressed: action.run,
                        child: Text(action.label),
                      ),
                  ],
                ),
              ),
            if (!_busy && !_failed && _hasMore)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Center(
                  child: OutlinedButton(
                    onPressed: _load,
                    child: const Text('Xem thêm'),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _RecordCells extends StatelessWidget {
  const _RecordCells({required this.cells, this.heading = false});
  final List<BusinessCell> cells;
  final bool heading;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    child: Row(
      children: [
        for (final (index, cell) in cells.indexed)
          Expanded(
            flex: cell.width,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                cell.text,
                style: TextStyle(
                  fontWeight: heading || index == 0
                      ? FontWeight.w700
                      : FontWeight.normal,
                ),
              ),
            ),
          ),
        SizedBox(
          width: 22,
          child: heading ? null : const Icon(Icons.chevron_right, size: 18),
        ),
      ],
    ),
  );
}

class _CompactCells extends StatelessWidget {
  const _CompactCells({required this.cells, required this.headers});
  final List<BusinessCell> cells, headers;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                cells.first.text,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const Icon(Icons.chevron_right, size: 17),
          ],
        ),
        for (var index = 1; index < cells.length; index++)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${headers[index].text} · ${cells[index].text}',
              style: const TextStyle(color: BusinessPalette.muted),
            ),
          ),
      ],
    ),
  );
}

class BusinessFields extends StatelessWidget {
  const BusinessFields({super.key, required this.fields});
  final Map<String, String> fields;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final field in fields.entries) ...[
        Text(field.key, style: const TextStyle(color: BusinessPalette.muted)),
        const SizedBox(height: 3),
        SelectableText(
          field.value,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
      ],
    ],
  );
}
