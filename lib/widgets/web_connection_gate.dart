import 'package:flutter/material.dart';

import '../services/web_session.dart';
import '../screens/dashboard_screen.dart';

class WebConnectionGate extends StatefulWidget {
  final WebSession? session;
  final Widget? connectedChild;
  final String? setupToken;
  const WebConnectionGate({
    super.key,
    this.session,
    this.connectedChild,
    this.setupToken,
  });
  @override
  State<WebConnectionGate> createState() => _WebConnectionGateState();
}

class _WebConnectionGateState extends State<WebConnectionGate> {
  final username = TextEditingController(text: 'shami');
  final password = TextEditingController();
  final confirmation = TextEditingController();
  late final WebSession session;
  late String setupToken;
  bool checking = true, busy = false, configured = true, visible = false;
  String? error;
  @override
  void initState() {
    super.initState();
    session = widget.session ?? WebSession();
    setupToken = widget.setupToken ?? WebSession.takeSetupToken();
    WebSession.authenticated.addListener(changed);
    restore();
  }

  void changed() {
    if (mounted) setState(() {});
  }

  Future<void> restore() async {
    try {
      final data = await session.request('status');
      if (mounted) setState(() => configured = data['configured'] == true);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'تعذر الاتصال بالخادم؛ أعد المحاولة.');
      }
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  @override
  void dispose() {
    WebSession.authenticated.removeListener(changed);
    password.clear();
    confirmation.clear();
    username.dispose();
    password.dispose();
    confirmation.dispose();
    if (widget.session == null) session.close();
    super.dispose();
  }

  Future<void> connect() async {
    if (busy) return;
    if (password.text.isEmpty ||
        (!configured &&
            (password.text.length < 12 ||
                confirmation.text != password.text))) {
      setState(
        () => error = configured
            ? 'أدخل كلمة المرور.'
            : 'استخدم 12 حرفًا على الأقل وتأكد من تطابق كلمتي المرور.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await session.request(configured ? 'login' : 'setup', {
        'username': username.text.trim(),
        'password': password.text,
        if (!configured) 'setup_token': setupToken,
      });
      password.clear();
      confirmation.clear();
      setupToken = '';
      configured = true;
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
      password.clear();
      confirmation.clear();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> logout() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await session.request('logout', {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تعذر إنهاء الجلسة على الخادم؛ حاول مجددًا.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (WebSession.authenticated.value) {
      if (widget.connectedChild == null) {
        return DashboardScreen(onLogout: logout);
      }
      return Stack(
        children: [
          widget.connectedChild ?? const DashboardScreen(),
          Positioned(
            right: 12,
            bottom: 12,
            child: FilledButton.tonalIcon(
              onPressed: busy ? null : logout,
              icon: const Icon(Icons.logout, size: 16),
              label: const Text('تسجيل الخروج'),
            ),
          ),
        ],
      );
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: AutofillGroup(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.insights,
                          size: 48,
                          color: Colors.tealAccent,
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'ارتقاء • منصة التحليل الكمي',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          configured
                              ? 'تسجيل دخول آمن'
                              : 'تعيين كلمة مرور حساب shami',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        if (checking)
                          const Center(child: CircularProgressIndicator())
                        else ...[
                          TextField(
                            controller: username,
                            enabled: !busy && configured,
                            textDirection: TextDirection.ltr,
                            autofillHints: const [AutofillHints.username],
                            autocorrect: false,
                            decoration: const InputDecoration(
                              labelText: 'اسم المستخدم',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: password,
                            obscureText: !visible,
                            enabled: !busy,
                            textDirection: TextDirection.ltr,
                            autocorrect: false,
                            enableSuggestions: false,
                            autofillHints: [
                              configured
                                  ? AutofillHints.password
                                  : AutofillHints.newPassword,
                            ],
                            onSubmitted: (_) => connect(),
                            decoration: InputDecoration(
                              labelText: 'كلمة المرور',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: visible
                                    ? 'إخفاء كلمة المرور'
                                    : 'إظهار كلمة المرور',
                                onPressed: () =>
                                    setState(() => visible = !visible),
                                icon: Icon(
                                  visible
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                              ),
                            ),
                          ),
                          if (!configured) ...[
                            const SizedBox(height: 16),
                            TextField(
                              controller: confirmation,
                              obscureText: true,
                              enabled: !busy,
                              textDirection: TextDirection.ltr,
                              autocorrect: false,
                              enableSuggestions: false,
                              autofillHints: const [AutofillHints.newPassword],
                              decoration: const InputDecoration(
                                labelText: 'تأكيد كلمة المرور',
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          const Text(
                            'تبقى مفاتيح Binance وGemini على الخادم. الحساب الأساسي للقراءة فقط.',
                            textAlign: TextAlign.center,
                          ),
                          if (!configured && setupToken.isEmpty)
                            const Text(
                              'افتح رابط التهيئة الآمن على هذا الجهاز لتعيين كلمة المرور.',
                              style: TextStyle(color: Colors.amber),
                            ),
                          if (error != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                error!,
                                style: const TextStyle(color: Colors.redAccent),
                              ),
                            ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed:
                                busy || (!configured && setupToken.isEmpty)
                                ? null
                                : connect,
                            child: Text(
                              busy
                                  ? 'جارٍ التحقق…'
                                  : configured
                                  ? 'تسجيل الدخول'
                                  : 'حفظ كلمة المرور والدخول',
                            ),
                          ),
                          if (error != null)
                            TextButton(
                              onPressed: busy ? null : restore,
                              child: const Text('إعادة الاتصال'),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
