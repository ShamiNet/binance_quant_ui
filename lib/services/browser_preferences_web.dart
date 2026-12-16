import 'package:web/web.dart' as web;
String takeWebSetupToken() {
  final fragment = Uri.base.fragment;
  if (!fragment.startsWith('setup=')) return '';
  final token = fragment.substring(6);
  web.window.history.replaceState(null, '', Uri.base.replace(fragment: '').toString());
  return token;
}
String? readBrowserPreference(String key)=>web.window.localStorage.getItem('irtiqaa.$key');
void writeBrowserPreference(String key,String value)=>web.window.localStorage.setItem('irtiqaa.$key',value);
