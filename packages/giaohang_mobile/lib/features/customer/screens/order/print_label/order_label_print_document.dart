import 'dart:convert';

import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/order_cargo_utils.dart';
import 'order_label_summary.dart';
import 'order_print_label_strings.dart';

String orderLabelPrintDocument({
  required OrderModel order,
  required OrderLabelSummary summary,
  required int copies,
  required String? qrSvg,
}) {
  final recipient = [order.recipientName, order.recipientPhone]
      .whereType<String>()
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .join(' · ');
  final collection = summary.amount > 0
      ? '${OrderPrintLabelStrings.collectOnDelivery} · ${summary.formattedAmount}'
      : OrderPrintLabelStrings.noCollection;
  final qr = qrSvg == null
      ? ''
      : '<footer>$qrSvg<span>${OrderPrintLabelStrings.scanCaption}</span></footer>';
  final label =
      '''
<article>
  <header><strong>${OrderPrintLabelStrings.brand}</strong>
    <b>${OrderPrintLabelStrings.labelTitle}<br>${OrderPrintLabelStrings.serviceLabel(order.serviceType)}</b>
  </header>
  <p class="code">${const HtmlEscape().convert(summary.code)}</p>
  ${_block(OrderPrintLabelStrings.recipient, recipient)}
  ${_block(OrderPrintLabelStrings.deliveryAddress, order.deliveryAddress)}
  ${_block(OrderPrintLabelStrings.pickupAddress, order.pickupAddress)}
  <p class="collection">$collection</p>
  ${_block(OrderPrintLabelStrings.cargo, cargoNameOrFallback(order))}
  ${_block(OrderPrintLabelStrings.note, order.note)}
  $qr
</article>
''';
  return '''
<!doctype html>
<html lang="vi"><head><meta charset="utf-8">
<title>${OrderPrintLabelStrings.screenTitle}</title>
<style>
  @page { size: 105mm 148mm; margin: 5mm }
  * { box-sizing: border-box }
  body { margin: 0; color: #000; font: 10pt/1.23 Arial, sans-serif }
  article { width: 95mm; border: .35mm solid; padding: 4mm;
    min-height: 136mm; display: flex; flex-direction: column }
  article + article { break-before: page }
  header, footer { display: flex; align-items: center; gap: 3mm }
  header { justify-content: space-between }
  header strong { font-size: 15pt }
  header b, section b { font-size: 8pt }
  header b { text-align: right }
  p { margin: 0; overflow-wrap: anywhere; white-space: pre-line }
  .code { font: bold 12pt monospace; border-bottom: .3mm solid;
    padding-bottom: 2mm; margin: 1mm 0 3mm }
  section { margin-bottom: 2mm }
  .collection { font-size: 13pt; font-weight: bold; border: .4mm solid;
    padding: 2mm; margin-bottom: 3mm }
  footer { margin-top: auto; padding-top: 2mm; break-inside: avoid }
  footer svg { width: 30mm; height: 30mm; flex: 0 0 30mm }
</style></head><body>${List.filled(copies, label).join()}</body></html>
''';
}

String _block(String label, String? value) {
  final text = value?.trim() ?? '';
  final escaped = const HtmlEscape().convert(
    text.isEmpty ? OrderPrintLabelStrings.noData : text,
  );
  return '<section><b>$label</b><p>$escaped</p></section>';
}
