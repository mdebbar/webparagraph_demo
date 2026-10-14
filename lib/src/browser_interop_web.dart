import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart';

bool detectWebParagraphEnabled() {
  try {
    // The webparagraph CanvasKit variant compiles with skia_canvaskit_enable_bidi = true
    // and skia_canvaskit_enable_paragraph = false (omitting ParagraphBuilder while exposing
    // Bidi and legacy CodeUnits).
    final canvaskit = window['flutterCanvasKit'] as JSObject?;
    if (canvaskit != null &&
        ((canvaskit.has('Bidi') && !canvaskit.has('ParagraphBuilder')) ||
            canvaskit.has('CodeUnits'))) {
      return true;
    }
  } catch (e) {
    // Ignore errors in detection
  }

  return false;
}

bool detectBrowserSupportsTextClusters() {
  try {
    final canvas = HTMLCanvasElement();
    final ctx = canvas.context2D;
    // The Text Clusters API is currently experimental behind
    // chrome://flags/#enable-experimental-web-platform-features.
    final metrics = ctx.measureText('a');
    return metrics['getTextClusters'] != null;
  } catch (e) {
    return false;
  }
}

String getCurrentLocationHref() => window.location.href;

String getTopLocationHref() => (window.top ?? window).location.href;

void setTopLocationHref(String href) {
  (window.top ?? window).location.href = href;
}

bool isWindowSelfNotTop() => window.self != window.top;

void listenToWindowMessages(void Function(String jsonStr) onMessage) {
  window.addEventListener(
    'message',
    ((Event event) {
      final messageEvent = event as MessageEvent;
      final rawData = messageEvent.data;
      if (rawData == null || !rawData.typeofEquals('string')) {
        return;
      }
      final jsonStr = (rawData as JSString).toDart;
      onMessage(jsonStr);
    }).toJS,
  );
}

void postStringToParentWindow(String message) {
  final parentWindow = window.parent;
  if (parentWindow == null || parentWindow == window.self) {
    return;
  }
  parentWindow.postMessage(message.toJS, '*'.toJS);
}
