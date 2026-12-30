import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../utils/constants.dart';
import '../../../utils/formatters.dart';
import '../../components/feedback.dart';
import '../../data/models/app_order.dart';
import 'tax_rates_view.dart';

/// Opens the phone's print screen, which can also save a PDF.
Future<void> printOrder(AppOrder order) => guarded(() async {
  final photo = await _loadPhoto(order.imageUrl);
  try {
    await Printing.layoutPdf(
      name: '${Constants.appName} ${shortId(order.id)}',
      onLayout: (format) => _buildPdf(order, photo, format),
    );
  } finally {
    photo?.dispose();
  }
}, failure: 'Could not print this order. Please try again.');

/// Null when there is no photo or it does not load; the slip still prints.
Future<ui.Image?> _loadPhoto(String url) async {
  if (url.isEmpty) return null;
  final result = Completer<ui.Image?>();
  final stream = CachedNetworkImageProvider(
    url,
  ).resolve(ImageConfiguration.empty);
  final listener = ImageStreamListener(
    (info, _) {
      if (!result.isCompleted) result.complete(info.image.clone());
      info.dispose();
    },
    onError: (e, _) {
      debugPrint('Could not load the photo to print: $e');
      if (!result.isCompleted) result.complete(null);
    },
  );
  stream.addListener(listener);
  try {
    return await result.future.timeout(
      const Duration(seconds: 15),
      onTimeout: () => null,
    );
  } finally {
    stream.removeListener(listener);
  }
}

/// Flutter draws the pages and the PDF only holds the pictures, because the
/// PDF library cannot join Hindi letters.
Future<Uint8List> _buildPdf(
  AppOrder order,
  ui.Image? photo,
  PdfPageFormat format,
) async {
  final document = pw.Document(title: 'Order ${shortId(order.id)}');
  final slip = _Slip(order, photo, format.width);
  for (final page in slip.paginate(format.height)) {
    final picture = page.draw(slip.margin);
    final image = await picture.toImage(
      (page.size.width * _Page.scale).round(),
      (page.size.height * _Page.scale).round(),
    );
    picture.dispose();
    final bytes = await image.toByteData();
    final raw = pw.RawImage(
      bytes: bytes!.buffer.asUint8List(),
      width: image.width,
      height: image.height,
    );
    image.dispose();
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(page.size.width, page.size.height),
        build: (_) => pw.Image(raw, fit: pw.BoxFit.fill),
      ),
    );
  }
  return document.save();
}

/// A part of the slip that is never split across pages.
class _Block {
  const _Block(this.height, this.paint);

  final double height;
  final void Function(Canvas canvas, Offset offset) paint;
}

class _Page {
  const _Page(this.size, this.blocks);

  /// Pixels per point: about 215 dpi.
  static const scale = 3.0;

  final Size size;
  final List<_Block> blocks;

  ui.Picture draw(double margin) {
    final recorder = ui.PictureRecorder();
    final canvas =
        Canvas(recorder)
          ..scale(scale)
          ..drawColor(Colors.white, BlendMode.src);
    var y = margin;
    for (final block in blocks) {
      block.paint(canvas, Offset(margin, y));
      y += block.height;
    }
    return recorder.endRecording();
  }
}

/// Lays out one order for paper of any width, from A4 to receipt rolls.
class _Slip {
  _Slip(this.order, this.photo, this.pageWidth);

  final AppOrder order;
  final ui.Image? photo;
  final double pageWidth;

  bool get _isNarrow => pageWidth < 300;
  double get margin => _isNarrow ? 10 : 36;
  double get _width => pageWidth - 2 * margin;
  double get _fontSize => _isNarrow ? 9 : 12;

  List<_Page> paginate(double pageHeight) {
    final blocks = _blocks();
    if (!pageHeight.isFinite) {
      final height = blocks.fold<double>(0, (sum, b) => sum + b.height);
      return [_Page(Size(pageWidth, height + 2 * margin), blocks)];
    }
    final available = pageHeight - 2 * margin;
    final pages = <List<_Block>>[[]];
    var used = 0.0;
    for (final block in blocks) {
      if (used + block.height > available && pages.last.isNotEmpty) {
        pages.add([]);
        used = 0;
      }
      pages.last.add(block);
      used += block.height;
    }
    return [for (final page in pages) _Page(Size(pageWidth, pageHeight), page)];
  }

  List<_Block> _blocks() {
    final createdAt = order.createdAt;
    final address = order.address;
    final total = order.total;
    final photo = this.photo;
    final lines = order.listLines;
    return [
      _row(
        Constants.appName,
        end: 'Order #${shortId(order.id)}',
        size: _fontSize * 1.4,
        isBold: true,
      ),
      if (createdAt != null) _row(formatDateTime(createdAt)),
      _divider(),
      if (address != null) ...[
        _row(address.name, end: address.phone, isBold: true),
        _row(address.summary),
      ] else
        _row(order.customerName, isBold: true),
      _divider(),
      for (final line in lines) _row(line, hasBox: true),
      for (final item in order.items)
        _row(
          '${item.quantity} × ${item.name}',
          end: formatRupees(item.total),
          hasBox: true,
        ),
      if (lines.isNotEmpty || order.items.isNotEmpty) _divider(),
      for (final tax in order.taxes)
        _row(
          'CGST ${formatRate(tax.rate / 2)}% + SGST ${formatRate(tax.rate / 2)}%'
          ' on ${formatRupees(tax.taxable)}',
          end: formatRupees(tax.cgst + tax.sgst),
          size: _fontSize * 0.85,
        ),
      if (order.taxes.isNotEmpty)
        _row('GST is included in the prices.', size: _fontSize * 0.85),
      if (order.deliveryFee case final fee?)
        _row('Delivery fee', end: fee == 0 ? 'Free' : formatRupees(fee)),
      if (total != null)
        _row(
          'Total',
          end: formatRupees(total),
          size: _fontSize * 1.2,
          isBold: true,
        ),
      _row(order.paymentSummary),
      if (photo != null) ...[
        _gap(_fontSize),
        // Without text the photo is the list, so it gets more room.
        _photo(photo, maxHeight: lines.isEmpty ? 480 : 240),
      ] else if (order.imageUrl.isNotEmpty)
        _row('The photo of the list did not load.'),
    ];
  }

  _Block _gap(double height) => _Block(height, (_, _) {});

  _Block _divider() => _Block(
    _fontSize * 1.4,
    (canvas, offset) => canvas.drawLine(
      offset.translate(0, _fontSize * 0.7),
      offset.translate(_width, _fontSize * 0.7),
      Paint()
        ..color = Colors.black54
        ..strokeWidth = 0.7,
    ),
  );

  _Block _row(
    String text, {
    String end = '',
    double? size,
    bool isBold = false,
    bool hasBox = false,
  }) {
    final style = TextStyle(
      fontFamily: 'Poppins',
      fontSize: size ?? _fontSize,
      fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
      height: 1.5,
      color: Colors.black,
    );
    TextPainter layOut(String text, double maxWidth) => TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: max(maxWidth, 1));

    final boxSize = _fontSize * 0.95;
    final indent = hasBox ? boxSize + _fontSize * 0.7 : 0.0;
    final endPainter = layOut(end, _width / 2);
    final endSpace = end.isEmpty ? 0 : endPainter.width + _fontSize;
    final painter = layOut(text, _width - indent - endSpace);
    final gap = hasBox ? _fontSize * 0.35 : 0;
    return _Block(max(painter.height, endPainter.height) + gap, (
      canvas,
      offset,
    ) {
      if (hasBox) {
        canvas.drawRect(
          offset.translate(0.5, _fontSize * 0.28) & Size.square(boxSize),
          Paint()
            ..color = Colors.black
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9,
        );
      }
      painter.paint(canvas, offset.translate(indent, 0));
      endPainter.paint(canvas, offset.translate(_width - endPainter.width, 0));
    });
  }

  _Block _photo(ui.Image photo, {required double maxHeight}) {
    final scale = min(_width / photo.width, maxHeight / photo.height);
    final size = Size(photo.width * scale, photo.height * scale);
    return _Block(
      size.height,
      (canvas, offset) => canvas.drawImageRect(
        photo,
        Offset.zero & Size(photo.width.toDouble(), photo.height.toDouble()),
        offset & size,
        Paint()..filterQuality = FilterQuality.medium,
      ),
    );
  }
}
