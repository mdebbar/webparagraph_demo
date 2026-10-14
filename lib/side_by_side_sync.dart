import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart';

bool isEmbeddedInSideBySide() {
  final uri = Uri.parse(window.location.href);
  if (uri.queryParameters.containsKey('sbs_pane')) {
    return true;
  }
  return window.self != window.top;
}

int initialSectionFromUrl(int maxSections) {
  final uri = Uri.parse(window.location.href);
  final raw = uri.queryParameters['section'];
  if (raw == null) {
    return 0;
  }
  final parsed = int.tryParse(raw);
  if (parsed == null || parsed < 0 || parsed >= maxSections) {
    return 0;
  }
  return parsed;
}

void navigateToEngineMode(String mode, int sectionIndex) {
  final currentHref =
      (window.top ?? window).location.href;
  final uri = Uri.parse(currentHref);
  final newParams = <String, String>{};

  for (final entry in uri.queryParameters.entries) {
    if (entry.key != 'ck' &&
        entry.key != 'wp' &&
        entry.key != 'sbs' &&
        entry.key != 'compare' &&
        entry.key != 'sbs_pane' &&
        entry.key != 'section') {
      newParams[entry.key] = entry.value;
    }
  }

  if (mode == 'ck') {
    newParams['ck'] = '';
  } else if (mode == 'wp') {
    newParams['wp'] = '';
  } else if (mode == 'sbs') {
    newParams['sbs'] = '';
  }

  if (sectionIndex > 0) {
    newParams['section'] = sectionIndex.toString();
  }

  final targetPath = uri.path.endsWith('/compare.html') && mode != 'sbs'
      ? uri.path.substring(0, uri.path.length - 'compare.html'.length)
      : uri.path;

  final targetUri = uri.replace(
    path: targetPath,
    queryParameters: newParams,
  );
  (window.top ?? window).location.href = targetUri.toString();
}

sealed class SyncMessage {
  const SyncMessage();
}

class SectionSyncMessage extends SyncMessage {
  final int sectionIndex;
  const SectionSyncMessage({required this.sectionIndex});
}

class ScrollSyncMessage extends SyncMessage {
  final double offset;
  const ScrollSyncMessage({required this.offset});
}

class PolyglotSyncMessage extends SyncMessage {
  final String region;
  final int sampleIndex;
  final int mainSampleIndex;
  final String customText;
  final double tabScrollOffset;

  const PolyglotSyncMessage({
    required this.region,
    required this.sampleIndex,
    required this.mainSampleIndex,
    required this.customText,
    required this.tabScrollOffset,
  });
}

class EmojiSyncMessage extends SyncMessage {
  final int zwjIndex;
  const EmojiSyncMessage({required this.zwjIndex});
}

class EmojiPopSyncMessage extends SyncMessage {
  final String emoji;
  final double relativeX;
  final double relativeY;

  const EmojiPopSyncMessage({
    required this.emoji,
    required this.relativeX,
    required this.relativeY,
  });
}

class MetricsSyncMessage extends SyncMessage {
  final String text;
  final double fontSize;
  final bool showXRay;
  final bool hasHover;
  final double hoverX;
  final double hoverY;
  final int lockedClusterIndex;

  const MetricsSyncMessage({
    required this.text,
    required this.fontSize,
    required this.showXRay,
    required this.hasHover,
    required this.hoverX,
    required this.hoverY,
    required this.lockedClusterIndex,
  });
}

class CustomFontsSyncMessage extends SyncMessage {
  final String customText;
  final double fontSize;
  final double letterSpacing;
  final double lineHeight;

  const CustomFontsSyncMessage({
    required this.customText,
    required this.fontSize,
    required this.letterSpacing,
    required this.lineHeight,
  });
}

class SideBySideSync {
  static final SideBySideSync instance = SideBySideSync._();

  final ObserverList<ValueChanged<SyncMessage>> _listeners =
      ObserverList<ValueChanged<SyncMessage>>();
  bool _initialized = false;

  SideBySideSync._();

  void ensureInitialized() {
    if (_initialized) {
      return;
    }
    _initialized = true;

    window.addEventListener(
      'message',
      ((Event event) {
        final messageEvent = event as MessageEvent;
        final rawData = messageEvent.data;
        if (rawData == null || !rawData.typeofEquals('string')) {
          return;
        }
        final jsonStr = (rawData as JSString).toDart;
        _handleIncomingJson(jsonStr);
      }).toJS,
    );

    _postPayload(<String, Object?>{
      'sbsSync': true,
      'type': 'ready',
    });
  }

  void addListener(ValueChanged<SyncMessage> listener) {
    ensureInitialized();
    _listeners.add(listener);
  }

  void removeListener(ValueChanged<SyncMessage> listener) {
    _listeners.remove(listener);
  }

  void sendSection(int sectionIndex) {
    _postPayload(<String, Object?>{
      'sbsSync': true,
      'type': 'section',
      'sectionIndex': sectionIndex,
    });
  }

  void sendScroll(double offset) {
    _postPayload(<String, Object?>{
      'sbsSync': true,
      'type': 'scroll',
      'offset': offset,
    });
  }

  void sendPolyglot({
    required String region,
    required int sampleIndex,
    required int mainSampleIndex,
    required String customText,
    required double tabScrollOffset,
  }) {
    _postPayload(<String, Object?>{
      'sbsSync': true,
      'type': 'polyglot',
      'region': region,
      'sampleIndex': sampleIndex,
      'mainSampleIndex': mainSampleIndex,
      'customText': customText,
      'tabScrollOffset': tabScrollOffset,
    });
  }

  void sendEmojiZwj(int zwjIndex) {
    _postPayload(<String, Object?>{
      'sbsSync': true,
      'type': 'emoji',
      'zwjIndex': zwjIndex,
    });
  }

  void sendEmojiPop({
    required String emoji,
    required double relativeX,
    required double relativeY,
  }) {
    _postPayload(<String, Object?>{
      'sbsSync': true,
      'type': 'emoji_pop',
      'emoji': emoji,
      'relativeX': relativeX,
      'relativeY': relativeY,
    });
  }

  void sendMetrics({
    required String text,
    required double fontSize,
    required bool showXRay,
    required bool hasHover,
    required double hoverX,
    required double hoverY,
    required int lockedClusterIndex,
  }) {
    _postPayload(<String, Object?>{
      'sbsSync': true,
      'type': 'metrics',
      'text': text,
      'fontSize': fontSize,
      'showXRay': showXRay,
      'hasHover': hasHover,
      'hoverX': hoverX,
      'hoverY': hoverY,
      'lockedClusterIndex': lockedClusterIndex,
    });
  }

  void sendCustomFonts({
    required String customText,
    required double fontSize,
    required double letterSpacing,
    required double lineHeight,
  }) {
    _postPayload(<String, Object?>{
      'sbsSync': true,
      'type': 'fonts',
      'customText': customText,
      'fontSize': fontSize,
      'letterSpacing': letterSpacing,
      'lineHeight': lineHeight,
    });
  }

  void _postPayload(Map<String, Object?> payload) {
    if (!isEmbeddedInSideBySide()) {
      return;
    }
    final parentWindow = window.parent;
    if (parentWindow == null || parentWindow == window.self) {
      return;
    }
    final encoded = jsonEncode(payload);
    parentWindow.postMessage(encoded.toJS, '*'.toJS);
  }

  void _handleIncomingJson(String jsonStr) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonStr);
    } catch (_) {
      return;
    }
    if (decoded is! Map<String, Object?>) {
      return;
    }
    if (decoded['sbsSync'] != true) {
      return;
    }
    final type = decoded['type'];
    if (type is! String) {
      return;
    }

    switch (type) {
      case 'section':
        final idx = decoded['sectionIndex'];
        if (idx is num) {
          _notify(SectionSyncMessage(sectionIndex: idx.toInt()));
        }
      case 'scroll':
        final offset = decoded['offset'];
        if (offset is num) {
          _notify(ScrollSyncMessage(offset: offset.toDouble()));
        }
      case 'polyglot':
        final region = decoded['region'];
        final sampleIndex = decoded['sampleIndex'];
        final mainSampleIndex = decoded['mainSampleIndex'];
        final customText = decoded['customText'];
        final tabScrollOffset = decoded['tabScrollOffset'];
        if (region is String &&
            sampleIndex is num &&
            mainSampleIndex is num &&
            customText is String &&
            tabScrollOffset is num) {
          _notify(
            PolyglotSyncMessage(
              region: region,
              sampleIndex: sampleIndex.toInt(),
              mainSampleIndex: mainSampleIndex.toInt(),
              customText: customText,
              tabScrollOffset: tabScrollOffset.toDouble(),
            ),
          );
        }
      case 'emoji':
        final zwjIndex = decoded['zwjIndex'];
        if (zwjIndex is num) {
          _notify(EmojiSyncMessage(zwjIndex: zwjIndex.toInt()));
        }
      case 'emoji_pop':
        final emoji = decoded['emoji'];
        final rx = decoded['relativeX'];
        final ry = decoded['relativeY'];
        if (emoji is String && rx is num && ry is num) {
          _notify(
            EmojiPopSyncMessage(
              emoji: emoji,
              relativeX: rx.toDouble(),
              relativeY: ry.toDouble(),
            ),
          );
        }
      case 'metrics':
        final text = decoded['text'];
        final fontSize = decoded['fontSize'];
        final showXRay = decoded['showXRay'];
        final hasHover = decoded['hasHover'];
        final hoverX = decoded['hoverX'];
        final hoverY = decoded['hoverY'];
        final lockedClusterIndex = decoded['lockedClusterIndex'];
        if (text is String &&
            fontSize is num &&
            showXRay is bool &&
            hasHover is bool &&
            hoverX is num &&
            hoverY is num &&
            lockedClusterIndex is num) {
          _notify(
            MetricsSyncMessage(
              text: text,
              fontSize: fontSize.toDouble(),
              showXRay: showXRay,
              hasHover: hasHover,
              hoverX: hoverX.toDouble(),
              hoverY: hoverY.toDouble(),
              lockedClusterIndex: lockedClusterIndex.toInt(),
            ),
          );
        }
      case 'fonts':
        final customText = decoded['customText'];
        final fontSize = decoded['fontSize'];
        final letterSpacing = decoded['letterSpacing'];
        final lineHeight = decoded['lineHeight'];
        if (customText is String &&
            fontSize is num &&
            letterSpacing is num &&
            lineHeight is num) {
          _notify(
            CustomFontsSyncMessage(
              customText: customText,
              fontSize: fontSize.toDouble(),
              letterSpacing: letterSpacing.toDouble(),
              lineHeight: lineHeight.toDouble(),
            ),
          );
        }
    }
  }

  void _notify(SyncMessage message) {
    final snapshot = List<ValueChanged<SyncMessage>>.from(_listeners);
    for (final listener in snapshot) {
      if (_listeners.contains(listener)) {
        listener(message);
      }
    }
  }
}
