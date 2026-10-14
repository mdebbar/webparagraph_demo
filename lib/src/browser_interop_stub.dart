bool detectWebParagraphEnabled() => false;

bool detectBrowserSupportsTextClusters() => false;

String getCurrentLocationHref() => 'http://localhost/';

String getTopLocationHref() => 'http://localhost/';

void setTopLocationHref(String href) {}

bool isWindowSelfNotTop() => false;

void listenToWindowMessages(void Function(String jsonStr) onMessage) {}

void postStringToParentWindow(String message) {}
