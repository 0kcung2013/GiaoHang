const orderLabelBrowserCanPrint = false;

Uri? orderLabelBrowserScanBase() => null;

Future<void> printOrderLabelInBrowser(String document) async {
  throw UnsupportedError('Browser printing is unavailable');
}
