import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../quant_theme.dart';
import '../services/api_credentials.dart';
import '../services/quant_api_service.dart';

class BinanceReadAccountPanel extends StatefulWidget {
  final QuantApiService api;
  final ValueChanged<Map<String, dynamic>?>? onBalanceChanged;
  const BinanceReadAccountPanel({super.key, required this.api, this.onBalanceChanged});
  @override
  State<BinanceReadAccountPanel> createState() => _BinanceReadAccountPanelState();
}

class _BinanceReadAccountPanelState extends State<BinanceReadAccountPanel> {
  Map<String, dynamic>? _status, _ip, _balance;
  bool _busy = false;
  String? _error;

  @override
  void initState() { super.initState(); _refresh(); }

  Future<void> _refresh({bool balance = false}) async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final status = await widget.api.binanceReadAccount('status');
      if (mounted) { setState(() => _status = status); if (status['configured'] != true) widget.onBalanceChanged?.call(null); }
      final ip = await widget.api.binanceReadAccount('server-ip');
      if (mounted) setState(() => _ip = ip);
      if (balance && status['configured'] == true) {
        final result = await widget.api.binanceReadAccount('balance');
        if (mounted) { setState(() => _balance = result); widget.onBalanceChanged?.call(result); }
      }
    } catch (error) { if (mounted) { setState(() { _error = error.toString(); if (balance) _balance = null; }); if (balance) widget.onBalanceChanged?.call(null); } }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _connect() async {
    final result = await showDialog<Map<String, dynamic>>(context: context,
      builder: (_) => _AccountConnectDialog(api: widget.api, ip: _ip?['ip'] as String?));
    if (result != null && mounted) {
      widget.onBalanceChanged?.call(result);
      setState(() { _balance = result; _status = result; _error = null; _ip = result['server_ip'] as Map<String, dynamic>?; });
    }
  }

  Future<void> _tokenDialog() async {
    final controller = TextEditingController();
    try {
      await showDialog<void>(context: context, builder: (context) => AlertDialog(
        title: const Text('توكن ربط الحساب الأساسي'), content: SizedBox(width: 440,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(ApiCredentials.accountToken.isEmpty ? 'لم يُحمّل التوكن المحمي بعد.' : (kIsWeb ? 'التوكن متاح في ذاكرة جلسة المتصفح فقط.' : 'التوكن محمّل من مخزن Windows المحمي. لا تحتاج إلى نسخه للربط على هذا الجهاز.')),
            TextField(controller: controller, obscureText: true, autocorrect: false, enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'توكن بديل لهذه الجلسة فقط (اختياري)')),
          ])), actions: [
          if (ApiCredentials.accountToken.isNotEmpty) TextButton(onPressed: () async {
            await Clipboard.setData(ClipboardData(text: ApiCredentials.accountToken));
          }, child: const Text('نسخ التوكن')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق')),
          FilledButton(onPressed: () {
            if (controller.text.trim().isNotEmpty) ApiCredentials.accountToken = controller.text.trim();
            Navigator.pop(context);
          }, child: const Text('اعتماد للجلسة')),
        ]));
    } finally { controller.clear(); controller.dispose(); }
    if (mounted) _refresh();
  }

  Future<void> _disconnect() async {
    final yes = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('حذف ربط الحساب الأساسي؟'),
      content: const Text('يحذف المفاتيح المحفوظة من التطبيق فقط، ولا يلغي المفتاح من Binance.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف الربط'))]));
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.api.binanceReadAccount('disconnect', body: {});
      widget.onBalanceChanged?.call(null);
      if (mounted) setState(() { _status = {'configured': false}; _balance = null; _error = null; });
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('حساب Binance الأساسي • قراءة فقط', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: QuantTheme.cyan)),
    const SizedBox(height: 10),
    const Text('Mainnet • عرض محفظة Spot الحقيقية فقط. لا توجد أوامر شراء أو بيع أو سحب أو تحويل ضمن هذا الربط.'),
    const Text('بدّل الحساب من الشريط العلوي لعرض الرصيد التجريبي أو رصيد USDT الحقيقي.'),
    Text(kIsWeb ? 'المفاتيح محفوظة مشفرة على الخادم؛ جلسة الدخول تمنحك عرض الحساب دون نسخ أي توكن. لا تُرسل بيانات الحساب إلى مساعد Gemini.' : 'المفاتيح تُحفظ مشفرة على الخادم. التوكن الإداري يُحمّل من مخزن Windows المحمي. لا تُرسل بيانات الحساب إلى مساعد Gemini.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_status?['configured'] == true ? 'المفاتيح محفوظة • ${_status?['label'] ?? ''}' : 'الحساب الأساسي غير مربوط بعد'),
      const SizedBox(height: 10),
      const Text('أضف هذا العنوان في Binance ضمن Restrict access to trusted IPs only:'),
      Row(children: [Expanded(child: SelectableText(_ip?['ip']?.toString() ?? 'بانتظار التحقق من الخادم…',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20))),
        IconButton(tooltip: 'نسخ IP الخادم', onPressed: _ip?['verified'] == true ? () => Clipboard.setData(ClipboardData(text: _ip!['ip'] as String)) : null,
          icon: const Icon(Icons.copy))]),
      if (_ip != null) Text('تحقق عبر مصدرين • ${_ip!['verified_at']} UTC'),
      const SizedBox(height: 12),
      const Text('في Binance: فعّل Enable Reading فقط. عطّل التداول والسحب والتحويل وMargin وFutures. النافذة تقبل مفاتيح System Generated (HMAC).'),
      Wrap(spacing: 10, children: [
        FilledButton.icon(onPressed: _busy || _ip?['verified'] != true ? null : _connect,
          icon: const Icon(Icons.link), label: Text(_status?['configured'] == true ? 'تحديث المفاتيح وفحص القراءة' : 'ربط الحساب للقراءة فقط')),
        OutlinedButton.icon(onPressed: _busy ? null : () => _refresh(balance: true), icon: const Icon(Icons.refresh), label: const Text('فحص الصلاحيات وتحديث الرصيد')),
        if (!kIsWeb) TextButton.icon(onPressed: _busy ? null : _tokenDialog, icon: const Icon(Icons.key), label: const Text('التوكن المحمي')),
        if (_status?['configured'] == true) TextButton(onPressed: _busy ? null : _disconnect, child: const Text('حذف الربط')),
      ]),
    ]))),
    if (_busy) const LinearProgressIndicator(),
    if (_error != null) Padding(padding: const EdgeInsets.all(12), child: SelectableText(_error!, style: const TextStyle(color: QuantTheme.crimson))),
    if (_balance != null) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('الرصيد الحقيقي • Spot • قراءة فقط', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      Text('آخر قراءة: ${_balance!['fetched_at']} UTC'),
      const Text('المتاح والمجمّد بوحدة كل عملة. لا يشمل Funding أو Earn أو Futures، ولا يجمع العملات المختلفة كقيمة USDT.'),
      const SizedBox(height: 12),
      for (final row in _balance!['balances'] as List? ?? []) Padding(padding: const EdgeInsets.symmetric(vertical: 7),
        child: SelectableText('${row['asset']} • المتاح ${row['free']} • المجمّد ${row['locked']} • الإجمالي ${row['total']}')),
      if (_balance!['permissions']?['read_only'] == true) const Text('تم تأكيد صلاحيات القراءة وتقييد IP قبل هذه القراءة.'),
    ]))),
  ]);
}

class _AccountConnectDialog extends StatefulWidget {
  final QuantApiService api;
  final String? ip;
  const _AccountConnectDialog({required this.api, this.ip});
  @override
  State<_AccountConnectDialog> createState() => _AccountConnectDialogState();
}

class _AccountConnectDialogState extends State<_AccountConnectDialog> {
  final _key = TextEditingController(), _secret = TextEditingController();
  final _label = TextEditingController(text: 'حساب Binance الأساسي');
  bool _busy = false;
  String? _error;
  Future<void> _save() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final result = await widget.api.binanceReadAccount('connect', body: {
        'api_key': _key.text.trim(), 'api_secret': _secret.text.trim(), 'label': _label.text.trim()});
      if (mounted) { _key.clear(); _secret.clear(); Navigator.pop(context, result); }
    } catch (error) { if (mounted) setState(() => _error = error.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  void dispose() { _key.clear(); _secret.clear(); _key.dispose(); _secret.dispose(); _label.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
    title: const Text('ربط Binance الأساسي للقراءة فقط'), content: SizedBox(width: 490,
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('قيّد المفتاح بعنوان الخادم ${widget.ip ?? ''} وفعّل Enable Reading فقط. يتم فحص الصلاحيات قبل حفظ المفاتيح أو عرض الرصيد.'),
        TextField(controller: _label, maxLength: 60, decoration: const InputDecoration(labelText: 'اسم الحساب', counterText: '')),
        TextField(controller: _key, obscureText: true, autocorrect: false, enableSuggestions: false,
          decoration: const InputDecoration(labelText: 'Binance Mainnet API Key')),
        TextField(controller: _secret, obscureText: true, autocorrect: false, enableSuggestions: false,
          decoration: const InputDecoration(labelText: 'Binance Mainnet Secret Key')),
        if (_error != null) Text(_error!, style: const TextStyle(color: QuantTheme.crimson)),
        if (_busy) const LinearProgressIndicator(),
      ]))), actions: [TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('إلغاء')),
      FilledButton(onPressed: _busy ? null : _save, child: const Text('فحص وحفظ وعرض الرصيد'))]));
}
