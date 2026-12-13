import 'dart:convert';

import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/order_cargo_utils.dart';
import 'order_label_barcode.dart';
import 'order_label_summary.dart';
import 'order_print_label_strings.dart';

String orderLabelPrintDocument({
  required OrderModel order,
  required OrderLabelSummary summary,
  required int copies,
  required String? qrSvg,
}) {
  final recipientName = _escape(order.recipientName);
  final recipientPhone = _escape(order.recipientPhone);
  final hasCod = summary.amount > 0;
  final collection = hasCod
      ? '${OrderPrintLabelStrings.collectOnDelivery} · ${summary.formattedAmount}'
      : OrderPrintLabelStrings.noCollection;
  final weight = _weightLabel(order);
  final created = _formatDate(order.createdAt);
  final fragileMark = order.serviceType == 'fragile' ? '☑' : '☐';
  final expressMark = order.serviceType == 'express' ? '☑' : '☐';
  final barcode = orderLabelBarcodeHtml(summary.code);
  final qrBlock = qrSvg == null ? '' : '<div class="qr-box">$qrSvg</div>';

  final label =
      '''
<article>
  <header>
    <div class="brand-wrap">
      <div class="brand-mark">GH</div>
      <div>
        <strong>${OrderPrintLabelStrings.brand}</strong>
        <div class="sub">${OrderPrintLabelStrings.labelTitle} · $created</div>
      </div>
    </div>
    <span class="service-pill">${OrderPrintLabelStrings.serviceLabel(order.serviceType)}</span>
  </header>
  <div class="barcode-wrap">
    $barcode
    <p class="code">${const HtmlEscape().convert(summary.code)}</p>
  </div>
  ${_block(OrderPrintLabelStrings.pickupAddress, order.pickupAddress, compact: true)}
  <section class="recipient-box">
    <b>${OrderPrintLabelStrings.recipient}</b>
    <p class="recipient-name">$recipientName</p>
    <p class="recipient-phone">$recipientPhone</p>
    <b class="mt">${OrderPrintLabelStrings.deliveryAddress}</b>
    <p>${_escape(order.deliveryAddress)}</p>
  </section>
  <p class="collection ${hasCod ? 'cod' : 'nocod'}">$collection</p>
  <div class="cargo-grid">
    <div class="cargo-left">
      ${_block(OrderPrintLabelStrings.cargo, cargoNameOrFallback(order), compact: true)}
      ${_block(OrderPrintLabelStrings.note, order.note, compact: true)}
    </div>
    <div class="cargo-right">
      ${_block(OrderPrintLabelStrings.weight, weight, compact: true)}
      <b>${OrderPrintLabelStrings.handling}</b>
      <p class="flag">$fragileMark ${OrderPrintLabelStrings.fragileFlag}</p>
      <p class="flag">$expressMark ${OrderPrintLabelStrings.expressFlag}</p>
    </div>
  </div>
  <footer>
    $qrBlock
    <div class="sign-box">
      <b>${OrderPrintLabelStrings.signatureTitle}</b>
      <div class="sign-caption">${qrSvg != null ? OrderPrintLabelStrings.scanCaption : OrderPrintLabelStrings.signatureHint}</div>
      <div class="sign-line">${OrderPrintLabelStrings.signatureHint}</div>
    </div>
  </footer>
</article>
''';
  return '''
<!doctype html>
<html lang="vi"><head><meta charset="utf-8">
<title>${OrderPrintLabelStrings.screenTitle}</title>
<style>
  @page { size: 105mm 148mm; margin: 4mm }
  * { box-sizing: border-box }
  body { margin: 0; color: #000; font: 9pt/1.22 Arial, sans-serif; -webkit-print-color-adjust: exact; print-color-adjust: exact }
  article { width: 97mm; border: .45mm solid #000; padding: 3mm;
    min-height: 138mm; display: flex; flex-direction: column; gap: 2mm }
  article + article { break-before: page }
  header { display: flex; align-items: center; justify-content: space-between;
    border-bottom: .45mm solid #000; padding-bottom: 1.8mm }
  .brand-wrap { display: flex; align-items: center; gap: 2mm }
  .brand-mark { width: 7.5mm; height: 7.5mm; background: #000; color: #fff;
    font: 900 9pt/7.5mm Arial, sans-serif; text-align: center; border-radius: 1.4mm }
  header strong { font-size: 13pt; letter-spacing: .5pt; display: block; line-height: 1.05 }
  .sub { font-size: 7pt; color: #333; font-weight: bold }
  .service-pill { background: #000; color: #fff; font: 900 8pt Arial, sans-serif;
    padding: 1.2mm 2.2mm; border-radius: 1mm; letter-spacing: .4pt }
  .barcode-wrap { border-bottom: .3mm solid #000; padding-bottom: 1.5mm; text-align: center }
  .barcode { display: flex; height: 8mm; width: 100%; margin: 0 auto 1mm }
  .code { font: 900 10.5pt monospace; letter-spacing: 1pt; margin: 0 }
  section { margin: 0 }
  section b, .cargo-right b { font-size: 7pt; color: #333; letter-spacing: .4pt; display: block }
  p { margin: 0; overflow-wrap: anywhere; white-space: pre-line }
  .compact p { font-size: 8.5pt }
  .recipient-box { border-top: .25mm dashed #555; padding-top: 1.5mm }
  .recipient-name { font-size: 12pt; font-weight: 900; line-height: 1.15 }
  .recipient-phone { font: 800 9pt monospace; margin-bottom: 1mm }
  .mt { margin-top: 1mm }
  .collection { font-size: 11.5pt; font-weight: 900; border: .45mm solid #000;
    padding: 1.8mm; text-align: center; letter-spacing: .4pt }
  .collection.cod { background: #000; color: #fff }
  .cargo-grid { display: flex; border: .3mm solid #000; flex: 1 }
  .cargo-left { flex: 3; padding: 1.8mm; border-right: .3mm solid #000; display: flex; flex-direction: column; gap: 1.5mm }
  .cargo-right { flex: 2; padding: 1.8mm }
  .flag { font-size: 8pt; font-weight: bold; margin-top: .8mm }
  footer { display: flex; align-items: stretch; gap: 2mm; break-inside: avoid }
  .qr-box { border: .3mm solid #000; padding: 1mm; flex: 0 0 23mm; display: flex; align-items: center; justify-content: center }
  .qr-box svg { width: 21mm; height: 21mm }
  .sign-box { flex: 1; border: .3mm solid #000; padding: 1.5mm; display: flex; flex-direction: column }
  .sign-box b { font-size: 7.5pt; display: block }
  .sign-caption { font-size: 7pt; color: #444 }
  .sign-line { margin-top: auto; border-top: .25mm solid #999; padding-top: .8mm; font-size: 6.8pt; color: #555 }
</style></head><body>${List.filled(copies, label).join()}</body></html>
''';
}

String _block(String label, String? value, {bool compact = false}) {
  return '<section class="${compact ? 'compact' : ''}"><b>$label</b><p>${_escape(value)}</p></section>';
}

String _escape(String? value) {
  final text = value?.trim() ?? '';
  return const HtmlEscape().convert(
    text.isEmpty ? OrderPrintLabelStrings.noData : text,
  );
}

String _weightLabel(OrderModel order) {
  final weight = order.itemWeightKg;
  if (weight == null || weight <= 0) return '—';
  final formatted = weight == weight.roundToDouble()
      ? weight.round().toString()
      : weight.toStringAsFixed(1);
  return '$formatted kg';
}

String _formatDate(DateTime dt) {
  final d = dt.day.toString().padLeft(2, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final h = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '$d/$m/${dt.year} $h:$min';
}
