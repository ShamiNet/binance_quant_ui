import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../quant_theme.dart';
import '../services/quant_api_service.dart';
import '../services/assistant_focus.dart';
import 'assistant_search_suggestions.dart';

class AssistantChatSession extends ChangeNotifier {
  String? id;
  bool chatBusy = false;
  void update() => notifyListeners();
}

class AssistantLauncher extends StatefulWidget {
  final QuantApiService api;
  final Map<String, dynamic> Function() contextSnapshot;
  const AssistantLauncher({super.key, required this.api, required this.contextSnapshot});
  @override
  State<AssistantLauncher> createState() => _AssistantLauncherState();
}

class _AssistantLauncherState extends State<AssistantLauncher> {
  final List<Map<String, dynamic>> _messages = [];
  final _session = AssistantChatSession();
  bool _open = false;
  @override
  void initState() { super.initState(); HardwareKeyboard.instance.addHandler(_key); }
  bool _key(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.f1) {
      _show(); return true;
    }
    return false;
  }
  Future<void> _show() async {
    if (_open) return;
    _open = true;
    try {
      await showDialog<void>(context: context, builder: (_) => LearningAssistantDialog(
        api: widget.api, messages: _messages, session: _session, contextSnapshot: widget.contextSnapshot,
        initialElement: AssistantFocus.title, elementHelp: AssistantFocus.help));
    } finally { _open = false; }
  }
  @override
  void dispose() { HardwareKeyboard.instance.removeHandler(_key); super.dispose(); }
  @override
  Widget build(BuildContext context) => MediaQuery.sizeOf(context).width < 600
    ? FloatingActionButton.small(heroTag: 'learning-assistant', onPressed: _show,
        tooltip: 'اسأل المساعد', child: const Icon(Icons.auto_awesome_outlined))
    : FloatingActionButton.extended(
    heroTag: 'learning-assistant', onPressed: _show,
    tooltip: 'مساعد التعلم (F1)', icon: const Icon(Icons.auto_awesome_outlined),
    label: const Text('اسأل المساعد • F1'));
}

class LearningAssistantDialog extends StatefulWidget {
  final QuantApiService api;
  final List<Map<String, dynamic>> messages;
  final Map<String, dynamic> Function() contextSnapshot;
  final String initialElement, elementHelp;
  final AssistantChatSession? session;
  const LearningAssistantDialog({super.key, required this.api, required this.messages,
    required this.contextSnapshot, this.initialElement = '', this.elementHelp = '', this.session});
  @override
  State<LearningAssistantDialog> createState() => _LearningAssistantDialogState();
}

class _LearningAssistantDialogState extends State<LearningAssistantDialog> {
  final _input = TextEditingController();
  late final _element = TextEditingController(text: widget.initialElement);
  final _scroll = ScrollController();
  bool _search = true, _shareContext = true, _busy = false, _loading = true;
  late String? _conversationId = widget.session?.id;
  Map<String, dynamic>? _status;
  String? _error;

  @override
  void initState() {
    super.initState();
    _busy = widget.session?.chatBusy ?? false;
    widget.session?.addListener(_sessionChanged);
    _loadStatus();
  }
  void _sessionChanged() {
    if (mounted) {
      setState(() {
      _busy = widget.session?.chatBusy ?? false;
      _conversationId = widget.session?.id;
      });
    }
  }
  Future<void> _loadStatus() async {
    try {
      final status = await widget.api.assistantRequest('status');
      if (mounted) setState(() => _status = status);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _configure({bool newProfile = false}) async {
    final result = await showDialog<Map<String, dynamic>>(context: context,
      builder: (_) => _GeminiSettingsDialog(api: widget.api, status: _status, newProfile: newProfile));
    if (result != null && mounted) setState(() { _status = result; _error = null; });
  }

  void _newChat() => setState(() {
    widget.messages.clear(); _conversationId = null; widget.session?.id = null; _error = null;
  });

  Future<void> _history() async {
    setState(() => _busy = true);
    try {
      final result = await widget.api.assistantRequest('conversations');
      if (!mounted) return;
      final chats = result['conversations'] as List? ?? [];
      final id = await showDialog<String>(context: context, builder: (context) => Directionality(
        textDirection: TextDirection.rtl, child: SimpleDialog(title: const Text('المحادثات المحفوظة'),
          children: [SizedBox(width: 520, height: 340, child: ListView(children: [
            if (chats.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('لا توجد محادثات محفوظة بعد.')),
            for (final chat in chats) ListTile(title: Text(chat['title'] as String),
              subtitle: Text('${chat['updated_at']} UTC'),
              onTap: () => Navigator.pop(context, chat['id'] as String)),
          ]))])));
      if (id == null) return;
      final chat = await widget.api.assistantRequest('conversations/$id');
      if (!mounted) return;
      setState(() {
        widget.messages.clear();
        widget.messages.addAll((chat['messages'] as List).map((m) => Map<String, dynamic>.from(m as Map)));
        _conversationId = id; widget.session?.id = id; _error = null;
      });
      _scrollBottom();
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _export(String format) async {
    if (_busy || widget.messages.isEmpty) return;
    setState(() => _busy = true);
    try {
      String content;
      final extension = format == 'json' ? 'json' : 'md';
      if (_conversationId != null && _error == null) {
        final result = await widget.api.assistantRequest('conversations/$_conversationId/export?format=$format');
        content = result['content'] as String;
      } else if (format == 'json') {
        content = const JsonEncoder.withIndent('  ').convert({'schema_version': 1, 'messages': widget.messages});
      } else {
        content = widget.messages.map((m) {
          final sources = ((m['sources'] as List?) ?? []).map((s) => '[${s['number']}] ${s['title']}: ${s['url']}').join('\n');
          return '${m['role'] == 'user' ? 'أنت' : 'المساعد'}\n\n${m['text']}\n\n$sources';
        }).join('\n\n');
      }
      if (!mounted) return;
      await FilePicker.saveFile(dialogTitle: 'تصدير المحادثة', fileName: 'irtiqaa-chat.$extension',
        bytes: Uint8List.fromList(utf8.encode(content)), mimeType: format == 'json' ? 'application/json' : 'text/markdown');
    } catch (error) { if (mounted) setState(() => _error = 'تعذر تصدير المحادثة: $error'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _deleteChat() async {
    final id = _conversationId;
    if (id == null || _busy) return;
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('حذف المحادثة الحالية؟'), content: const Text('ستُحذف من سجل الخادم. يمكنك تصديرها قبل الحذف.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف'))]));
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.api.assistantRequest('conversations/$id/remove', body: {});
      if (mounted) _newChat();
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _switchKey(String id) async {
    setState(() => _busy = true);
    try {
      final result = await widget.api.assistantRequest('active', body: {'profile_id': id});
      if (mounted) setState(() { _status = result; _error = null; });
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _send([String? suggestion, bool? searchOverride]) async {
    final question = (suggestion ?? _input.text).trim();
    if (_busy || question.isEmpty || _status?['configured'] != true) return;
    final history = widget.messages.where((m) => m['failed'] != true)
      .map((m) => {'role': m['role'], 'text': (m['text'] as String).length > 4096
        ? (m['text'] as String).substring(0, 4096) : m['text']}).toList();
    // Keep complete exchanges within the server's context budget.
    final recent = history.skip(history.length > 4 ? history.length - 4 : 0).toList();
    final snapshot = _shareContext ? widget.contextSnapshot() : <String, dynamic>{};
    if (_shareContext) {
      snapshot['element'] = _element.text.trim();
      if (_element.text.trim() == widget.initialElement) snapshot['element_help'] = widget.elementHelp;
    }
    final message = <String, dynamic>{'role': 'user', 'text': question};
    setState(() { _busy = true; _error = null; widget.messages.add(message); _input.clear(); });
    widget.session?.chatBusy = true;
    widget.session?.update();
    try {
      final result = await widget.api.assistantRequest('chat', body: {
        'message': question, 'history': recent, 'context': snapshot, 'use_search': searchOverride ?? _search,
        if (_conversationId != null) 'conversation_id': _conversationId});
      // Retain a completed reply if the user closed the window while waiting.
      widget.messages.add({'role': 'model', 'text': result['answer'], ...result});
      _conversationId = result['conversation_id'] as String?;
      widget.session?.id = _conversationId;
      _error = result['storage_warning'] as String?;
      if (widget.messages.length > 40) widget.messages.removeRange(0, widget.messages.length - 40);
      if (mounted) setState(() {});
      _scrollBottom();
    } catch (error) {
      message['failed'] = true;
      if (mounted) setState(() { _error = error.toString(); _input.text = question; });
    } finally {
      widget.session?.chatBusy = false;
      widget.session?.update();
      if (mounted) setState(() => _busy = false);
    }
  }

  void _scrollBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  });

  Widget _marketPreview() {
    final market = widget.contextSnapshot()['market'];
    if (market is! Map) return const Text('لا توجد أرقام عملة مرفقة من هذا التبويب حاليًا.');
    final displayed = market['displayed_prices'] as Map? ?? {};
    return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Wrap(
      spacing: 12, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text('الأرقام المرفقة: ${market['symbol']} • ${market['timeframe']} • السعر ${displayed['price'] ?? 'غير متاح'} USDT'),
        if (market['stale'] == true) const Text('اللقطة قديمة أو قيد التحديث', style: TextStyle(color: QuantTheme.amber)),
        TextButton.icon(onPressed: _busy || _status?['configured'] != true ? null : () => _send(
          'اشرح بيانات العملة والفريم والأرقام المرفقة الآن: السعر والإشارة والثقة والعتبة والدخول والوقف والأهداف المتاحة. لا تستخدم أمثلة افتراضية.', false),
          icon: const Icon(Icons.calculate_outlined, size: 18), label: const Text('شرح الأرقام مباشرة')),
      ]));
  }

  @override
  void dispose() { widget.session?.removeListener(_sessionChanged); _input.dispose(); _element.dispose(); _scroll.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl,
    child: Dialog(insetPadding: const EdgeInsets.all(18), child: SizedBox(width: 860,
      height: MediaQuery.sizeOf(context).height * .88, child: Padding(
      padding: const EdgeInsets.all(16), child: Column(children: [
        Row(children: [const Icon(Icons.auto_awesome, color: QuantTheme.cyan),
          const SizedBox(width: 8), const Expanded(child: Text('مساعد ارتقاء للتعلّم • Gemini',
            style: TextStyle(fontWeight: FontWeight.bold))),
          IconButton(tooltip: 'إعداد Gemini', onPressed: _busy ? null : _configure, icon: const Icon(Icons.settings_outlined)),
          IconButton(tooltip: 'محادثة جديدة', onPressed: _busy ? null : _newChat, icon: const Icon(Icons.add_comment_outlined)),
          IconButton(tooltip: 'إخفاء المساعد', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))]),
        const SizedBox(height: 6),
        const Text('البحث يبدأ عبر Google، ثم Yahoo عند تعذره، ويبقى الشرح عبر Gemini. تُحفظ المحادثات الناجحة على خادمك؛ يمكنك استعادتها وتصديرها أو حذفها.'),
        Wrap(spacing: 8, children: [
          TextButton.icon(onPressed: _busy ? null : _history, icon: const Icon(Icons.history), label: const Text('المحادثات المحفوظة')),
          PopupMenuButton<String>(tooltip: 'تصدير المحادثة', enabled: !_busy && widget.messages.isNotEmpty,
            onSelected: _export, itemBuilder: (_) => const [PopupMenuItem(value: 'markdown', child: Text('تصدير Markdown')),
              PopupMenuItem(value: 'json', child: Text('تصدير JSON'))], child: const Padding(padding: EdgeInsets.all(10),
                child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.download_outlined, size: 18), SizedBox(width: 6), Text('تصدير المحادثة')]))),
          if (_conversationId != null) TextButton.icon(onPressed: _busy ? null : _deleteChat,
            icon: const Icon(Icons.delete_outline), label: const Text('حذف المحادثة')),
        ]),
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('مفتاح Gemini النشط'),
          if ((_status?['profiles'] as List? ?? []).isNotEmpty) DropdownButton<String>(isExpanded: true,
            value: _status?['active_id'] as String?,
            items: [for (final profile in _status!['profiles'] as List)
              DropdownMenuItem(value: profile['id'] as String, child: Text('${profile['name']} • ${profile['model']}', overflow: TextOverflow.ellipsis))],
            onChanged: _busy ? null : (id) { if (id != null) _switchKey(id); })
          else const Text('لم يُحفظ مفتاح بعد.'),
          ])),
          const SizedBox(width: 12),
          FilledButton.icon(onPressed: _busy || _loading ? null : () => _configure(newProfile: true),
            icon: const Icon(Icons.add), label: const Text('إضافة مفتاح جديد')),
        ]),
        Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [Checkbox(value: _search, onChanged: _busy ? null : (v) => setState(() => _search = v!)), const Text('البحث في الإنترنت')]),
          Row(mainAxisSize: MainAxisSize.min, children: [Checkbox(value: _shareContext, onChanged: _busy ? null : (v) => setState(() => _shareContext = v!)), const Text('إرفاق بيانات العملة والأرقام المعروضة')]),
        ]),
        if (_shareContext) TextField(controller: _element, maxLength: 180,
          decoration: InputDecoration(labelText: 'العنصر الذي تريد فهمه (اختياري)',
            helperText: 'الشاشة: ${widget.contextSnapshot()['screen'] ?? ''}', counterText: '')),
        if (_shareContext) _marketPreview(),
        if (_loading) const LinearProgressIndicator(),
        if (!_loading && _status?['configured'] != true) TextButton.icon(onPressed: _configure,
          icon: const Icon(Icons.key), label: const Text('أضف مفتاح Gemini لبدء المحادثة')),
        if (_error != null) Padding(padding: const EdgeInsets.all(8),
          child: SelectableText(_error!, style: const TextStyle(color: QuantTheme.crimson))),
        if (_error != null && _search && !_busy && _input.text.trim().isNotEmpty)
          TextButton.icon(onPressed: () { setState(() => _search = false); _send(); },
            icon: const Icon(Icons.chat_bubble_outline), label: const Text('إعادة المحاولة دون بحث')),
        Expanded(child: ListView(controller: _scroll, children: [
          if (widget.messages.isEmpty) ...[
            const Padding(padding: EdgeInsets.all(16), child: Text('يمكنك سؤالي عن أي زر أو مؤشر أو فكرة في التداول. لعنصر يدعم وضع الشرح: أبقِ Ctrl مضغوطًا، مرّر المؤشر عليه، ثم اضغط F1.')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final question in ['اشرح بيانات العملة والأرقام المعروضة الآن', 'ما الفرق بين ثقة النموذج واحتمال الربح؟', 'كيف تُحسب الرسوم والانزلاق في تجربة 25 دولار؟'])
                ActionChip(label: Text(question), onPressed: _busy || _status?['configured'] != true ? null : () => _send(question)),
            ]),
          ],
          for (final message in widget.messages) _messageCard(message),
          if (_busy) const Padding(padding: EdgeInsets.all(16), child: Row(children: [
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 12), Text('جارٍ إعداد الشرح والتحقق من المصادر…')])),
        ])),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: TextField(controller: _input, minLines: 1, maxLines: 4, maxLength: 4096,
            decoration: const InputDecoration(hintText: 'اكتب سؤالك…', counterText: ''),
            enabled: !_busy,)), const SizedBox(width: 8),
          IconButton.filled(tooltip: 'إرسال السؤال', onPressed: _busy || _status?['configured'] != true ? null : _send,
            icon: const Icon(Icons.send)),
        ]),
      ])))));

  Widget _messageCard(Map<String, dynamic> message) {
    final user = message['role'] == 'user';
    final sources = message['sources'] as List? ?? [];
    return Card(color: user ? QuantTheme.raised : QuantTheme.surface,
      child: Padding(padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(user ? 'أنت' : 'مساعد ارتقاء', style: const TextStyle(color: QuantTheme.cyan))),
          IconButton(tooltip: 'نسخ النص', onPressed: () => Clipboard.setData(ClipboardData(text: message['text'] as String)),
            icon: const Icon(Icons.copy_outlined, size: 16))]),
        SelectableText(message['text'] as String, style: const TextStyle(height: 1.65)),
        if (message['interface_snapshot'] is Map && message['interface_snapshot']['market'] is Map)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(
            'لقطة الواجهة المستخدمة: ${message['interface_snapshot']['market']['symbol']} • ${message['interface_snapshot']['market']['timeframe']} • تحديث ${message['interface_snapshot']['market']['updated_at'] ?? 'غير معروف'}')),
        if (message['failed'] == true) const Text('لم تُرسل هذه الرسالة بنجاح.', style: TextStyle(color: QuantTheme.crimson)),
        if (!user) ...[
          const SizedBox(height: 8),
          Text(message['searched'] == true ? 'استُخدم البحث عبر ${message['search_provider'] ?? 'Google'} • المصادر أدناه' : 'لم تُرجع الخدمة بحثًا موثقًا لهذا الرد؛ قد يعتمد على معرفة النموذج.'),
          if (message['search_notice'] != null) Text(message['search_notice'] as String),
          if (message['truncated'] == true) const Text('وصل الرد إلى حد الطول؛ اطلب متابعة الشرح.'),
          for (final source in sources) TextButton.icon(onPressed: () async {
            try { await openAssistantSource(source['url'] as String); }
            catch (_) { if (mounted) setState(() => _error = 'تعذر فتح المصدر في المتصفح.'); }
          }, icon: const Icon(Icons.open_in_new, size: 15),
            label: Text('[${source['number']}] ${source['title']}')),
          if ((message['search_html'] as String? ?? '').isNotEmpty)
            AssistantSearchSuggestions(key: ValueKey(message), html: message['search_html'] as String),
        ],
      ])));
  }
}

class _GeminiSettingsDialog extends StatefulWidget {
  final QuantApiService api;
  final Map<String, dynamic>? status;
  final bool newProfile;
  const _GeminiSettingsDialog({required this.api, this.status, this.newProfile = false});
  @override
  State<_GeminiSettingsDialog> createState() => _GeminiSettingsDialogState();
}

class _GeminiSettingsDialogState extends State<_GeminiSettingsDialog> {
  final _key = TextEditingController();
  final _name = TextEditingController(text: 'المفتاح الرئيسي');
  late final _model = TextEditingController(text: widget.status?['model'] as String? ?? 'gemini-3.5-flash-lite');
  late String _editing = widget.newProfile ? 'new' : widget.status?['active_id'] as String? ?? 'new';
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _select(_editing);
  }
  void _select(String id) {
    _editing = id;
    _key.clear();
    final profiles = widget.status?['profiles'] as List? ?? [];
    final selected = profiles.where((p) => p['id'] == id);
    if (selected.isNotEmpty) {
      _name.text = selected.first['name'] as String;
      _model.text = selected.first['model'] as String;
    } else { _name.text = profiles.isEmpty ? 'المفتاح الرئيسي' : ''; }
  }
  Future<void> _save() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final result = await widget.api.assistantRequest('settings', body: {
        'name': _name.text.trim(), 'model': _model.text.trim(),
        if (_editing != 'new') 'profile_id': _editing,
        if (_key.text.trim().isNotEmpty) 'api_key': _key.text.trim()});
      if (mounted) { _key.clear(); Navigator.pop(context, result); }
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _remove() async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text('حذف ${_name.text}؟'), content: const Text('سيُحذف المفتاح المحفوظ من الخادم. يمكنك إضافته مجددًا لاحقًا.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف'))]));
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final result = await widget.api.assistantRequest('profiles/remove', body: {'profile_id': _editing});
      if (mounted) Navigator.pop(context, result);
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  void dispose() { _key.clear(); _key.dispose(); _model.dispose(); _name.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl,
    child: AlertDialog(title: const Text('ربط Gemini بأمان'), content: SizedBox(width: 450,
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('يُرسل المفتاح إلى خادم تطبيقك عبر HTTPS ويُحفظ بصلاحيات مقيدة. لا يُحفظ في التطبيق ولا يُرسل ضمن الأسئلة. اسم النموذج يجب أن يكون متاحًا لحسابك ويدعم البحث.'),
        const SizedBox(height: 12),
        DropdownButton<String>(isExpanded: true, value: _editing,
          items: [const DropdownMenuItem(value: 'new', child: Text('إضافة مفتاح جديد')),
            for (final profile in widget.status?['profiles'] as List? ?? [])
              DropdownMenuItem(value: profile['id'] as String, child: Text(profile['name'] as String))],
          onChanged: _busy ? null : (id) { if (id != null) setState(() => _select(id)); }),
        TextField(controller: _name, maxLength: 60, decoration: const InputDecoration(labelText: 'اسم للتعرّف على المفتاح', counterText: '')),
        TextField(controller: _key, obscureText: true, autocorrect: false, enableSuggestions: false,
          decoration: InputDecoration(labelText: 'Gemini API key', helperText: _editing != 'new' ? 'اتركه فارغًا للاحتفاظ بالمفتاح الحالي.' : 'ألصق المفتاح هنا، وليس في المحادثة.')),
        TextField(controller: _model, decoration: const InputDecoration(labelText: 'اسم نموذج Gemini')),
        if (_error != null) Text(_error!, style: const TextStyle(color: QuantTheme.crimson)),
        if (_busy) const LinearProgressIndicator(),
      ]))), actions: [
      if (_editing != 'new') TextButton(onPressed: _busy ? null : _remove, child: const Text('حذف المفتاح')),
      TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('إلغاء')),
      FilledButton(onPressed: _busy ? null : _save, child: const Text('تحقق واحفظ'))]));
}
