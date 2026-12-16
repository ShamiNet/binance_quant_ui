import 'dart:js_interop';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import 'package:url_launcher/url_launcher.dart';
Future<void> openAssistantSource(String value)async{
 final uri=Uri.tryParse(value);
 if(uri==null||uri.scheme!='https'||uri.host.isEmpty||uri.userInfo.isNotEmpty)return;
 await launchUrl(uri,mode:LaunchMode.externalApplication);
}
class AssistantSearchSuggestions extends StatelessWidget{
 final String html;
 const AssistantSearchSuggestions({super.key,required this.html});
 @override
 Widget build(BuildContext context)=>SizedBox(height:150,child:HtmlElementView.fromTagName(key:ValueKey(html),tagName:'iframe',onElementCreated:(element){
 final frame=element as web.HTMLIFrameElement;
 frame.setAttribute('sandbox','allow-popups allow-popups-to-escape-sandbox');
 frame.referrerPolicy='no-referrer';frame.style.width='100%';frame.style.height='100%';frame.style.border='0';
 frame.srcdoc='<html><head><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="default-src &#39;none&#39;; style-src &#39;unsafe-inline&#39;; img-src https: data:; script-src &#39;none&#39;; base-uri &#39;none&#39;; form-action &#39;none&#39;"></head><body>$html</body></html>'.toJS;
 }));
}
