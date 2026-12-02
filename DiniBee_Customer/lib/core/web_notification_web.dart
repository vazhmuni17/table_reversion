import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('Notification')
extension type _JsNotification._(JSObject _) implements JSObject {
  external factory _JsNotification(
    String title, [
    _JsNotificationOptions? options,
  ]);
}

extension type _JsNotificationOptions._(JSObject _) implements JSObject {
  external factory _JsNotificationOptions({
    String? body,
    String? tag,
  });
}

String? _currentNotificationPermission() {
  final notifObj = globalContext['Notification'];
  if (notifObj == null || !notifObj.isA<JSObject>()) return null;
  final perm = (notifObj as JSObject)['permission'];
  if (perm == null) return null;
  return perm.isA<JSString>() ? (perm as JSString).toDart : perm.dartify()?.toString();
}

Future<void> requestWebBrowserNotificationPermission() async {
  try {
    if (!globalContext.has('Notification')) return;
    final perm = _currentNotificationPermission();
    if (perm == 'default') {
      final notifObj = globalContext['Notification'] as JSObject;
      final promise = notifObj.callMethod<JSPromise<JSAny?>>('requestPermission'.toJS);
      await promise.toDart;
    }
  } catch (_) {}
}

Future<void> showWebBrowserNotification(
  String title,
  String message, {
  String? tag,
}) async {
  try {
    if (!globalContext.has('Notification')) return;
    var perm = _currentNotificationPermission();
    if (perm == 'default') {
      await requestWebBrowserNotificationPermission();
      perm = _currentNotificationPermission();
    }
    if (perm != 'granted') return;

    _JsNotification(
      title,
      _JsNotificationOptions(
        body: message,
        tag: (tag != null && tag.isNotEmpty) ? tag : null,
      ),
    );
  } catch (_) {}
}
