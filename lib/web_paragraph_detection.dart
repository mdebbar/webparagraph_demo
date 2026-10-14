import 'src/browser_interop.dart';

bool isWebParagraphEnabled() => detectWebParagraphEnabled();

bool browserSupportsTextClusters() => detectBrowserSupportsTextClusters();

bool isWebParagraphRequested() {
  final uri = Uri.parse(getCurrentLocationHref());
  return !uri.queryParameters.containsKey('ck');
}
