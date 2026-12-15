import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Opens a private PDF (tute, paper, answers) with the phone's own PDF renderer.
class PdfScreen extends StatefulWidget {
  const PdfScreen({super.key, required this.title, required this.bucket, required this.path});
  final String title;
  final String bucket;
  final String path;

  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  PdfControllerPinch? _ctrl;
  Uint8List? _image;
  Object? _error;
  int _page = 1;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final bytes = await context.appRead.api.fileBytes(widget.bucket, widget.path);
      if (RegExp(r'\.(jpe?g|png|webp)$', caseSensitive: false).hasMatch(widget.path)) {
        if (mounted) setState(() => _image = bytes);
        return;
      }
      final ctrl = PdfControllerPinch(document: PdfDocument.openData(bytes));
      if (!mounted) {
        ctrl.dispose();
        return;
      }
      setState(() => _ctrl = ctrl);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (_total > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Pill(app.t('page', {'n': _page, 'total': _total})),
              ),
            ),
        ],
      ),
      body: _error != null
          ? Center(child: ErrorView(error: _error!, onRetry: _load))
          : _image != null
              ? InteractiveViewer(maxScale: 5, child: Center(child: Image.memory(_image!)))
          : _ctrl == null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const LoadingDots(),
                    const SizedBox(height: 14),
                    Text(app.t('pdfLoading'), style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w700)),
                  ]),
                )
              : Container(
                  color: HM.primaryMist,
                  child: PdfViewPinch(
                    controller: _ctrl!,
                    onDocumentLoaded: (doc) => setState(() => _total = doc.pagesCount),
                    onPageChanged: (p) => setState(() => _page = p),
                    onDocumentError: (e) => setState(() => _error = e),
                  ),
                ),
    );
  }
}
