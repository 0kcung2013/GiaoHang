import 'package:flutter/material.dart';

import '../widgets/business_charts.dart';

typedef PreviewTableRow = ({List<String> cells, VoidCallback? open});

class PreviewDetailsTable extends StatelessWidget {
  const PreviewDetailsTable({
    super.key,
    required this.title,
    required this.headers,
    required this.rows,
    this.action,
  });
  final String title;
  final List<String> headers;
  final List<PreviewTableRow> rows;
  final Widget? action;

  @override
  Widget build(BuildContext context) => BusinessChartCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [BusinessChartTitle(title), if (action != null) action!],
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text(
              'Không có bản ghi phù hợp.',
              style: TextStyle(color: BusinessVisual.muted),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              final narrow =
                  box.maxWidth < 560 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!narrow)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: BusinessVisual.background,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: _cells(headers, heading: true),
                    ),
                  for (final row in rows) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(7),
                      onTap: row.open,
                      child: narrow
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 11,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row.cells.first,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  for (
                                    var index = 1;
                                    index < headers.length;
                                    index++
                                  )
                                    Text(
                                      '${headers[index]} · ${row.cells[index]}',
                                      style: const TextStyle(
                                        color: BusinessVisual.muted,
                                      ),
                                    ),
                                ],
                              ),
                            )
                          : _cells(row.cells, interactive: row.open != null),
                    ),
                    const Divider(height: 1, color: BusinessVisual.line),
                  ],
                ],
              );
            },
          ),
      ],
    ),
  );

  Widget _cells(
    List<String> labels, {
    bool heading = false,
    bool interactive = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    child: Row(
      children: [
        for (final (index, label) in labels.indexed)
          Expanded(
            flex: index == 0 ? 5 : 4,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                label,
                style: TextStyle(
                  color: heading ? BusinessVisual.muted : BusinessVisual.ink,
                  fontWeight: heading || index == 0
                      ? FontWeight.w700
                      : FontWeight.w400,
                ),
              ),
            ),
          ),
        SizedBox(
          width: 18,
          child: interactive ? const Icon(Icons.chevron_right, size: 18) : null,
        ),
      ],
    ),
  );
}

void showPreviewDetail(
  BuildContext context,
  String title,
  Map<String, String> fields,
) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final field in fields.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        field.key,
                        style: const TextStyle(
                          color: BusinessVisual.muted,
                          fontSize: 12,
                        ),
                      ),
                      SelectableText(
                        field.value,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Đóng'),
        ),
      ],
    ),
  );
}
