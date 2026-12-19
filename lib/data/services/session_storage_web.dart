// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

String? readStorage(String key) => html.window.localStorage[key];
void writeStorage(String key, String value) =>
    html.window.localStorage[key] = value;
void removeStorage(String key) => html.window.localStorage.remove(key);
