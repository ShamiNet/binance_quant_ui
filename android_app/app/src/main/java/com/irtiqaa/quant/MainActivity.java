package com.irtiqaa.quant;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Insets;
import android.net.Uri;
import android.net.http.SslError;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.Base64;
import android.view.Gravity;
import android.view.View;
import android.view.WindowInsets;
import android.webkit.CookieManager;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.SslErrorHandler;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;
import org.json.JSONObject;
import org.json.JSONTokener;
import java.io.OutputStream;
import java.util.UUID;
import java.util.Locale;

public final class MainActivity extends Activity {
    private static final int BACKGROUND = Color.rgb(7, 11, 20);
    private static final int EXPORT_REQUEST = 100;
    private static final int MAX_EXPORT = 4 * 1024 * 1024;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private FrameLayout root;
    private WebView web;
    private ProgressBar progress;
    private View errorOverlay;
    private byte[] pendingExport;
    private boolean exporting;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        if (Build.VERSION.SDK_INT >= 30) getWindow().setDecorFitsSystemWindows(false);
        root = new FrameLayout(this);
        root.setBackgroundColor(BACKGROUND);
        root.setOnApplyWindowInsetsListener((v, insets) -> {
            if (Build.VERSION.SDK_INT >= 30) {
                Insets bars = insets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
                Insets ime = insets.getInsets(WindowInsets.Type.ime());
                v.setPadding(bars.left, bars.top, bars.right, Math.max(bars.bottom, ime.bottom));
            } else {
                v.setPadding(insets.getSystemWindowInsetLeft(), insets.getSystemWindowInsetTop(),
                    insets.getSystemWindowInsetRight(), insets.getSystemWindowInsetBottom());
            }
            return Build.VERSION.SDK_INT >= 30 ? WindowInsets.CONSUMED : insets.consumeSystemWindowInsets();
        });
        setContentView(root);
        createWebView();
        if (Build.VERSION.SDK_INT >= 33) {
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(0, this::navigateBack);
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private void createWebView() {
        web = new WebView(this);
        web.setBackgroundColor(BACKGROUND);
        WebView.setWebContentsDebuggingEnabled(false);
        WebSettings settings = web.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        settings.setSafeBrowsingEnabled(true);
        settings.setSupportMultipleWindows(false);
        settings.setJavaScriptCanOpenWindowsAutomatically(false);
        settings.setBuiltInZoomControls(false);
        settings.setTextZoom(100);
        web.setImportantForAutofill(View.IMPORTANT_FOR_AUTOFILL_YES);
        CookieManager.getInstance().setAcceptCookie(true);
        CookieManager.getInstance().setAcceptThirdPartyCookies(web, false);
        root.addView(web, new FrameLayout.LayoutParams(-1, -1));
        progress = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
        root.addView(progress, new FrameLayout.LayoutParams(-1, (int) (3 * getResources().getDisplayMetrics().density)));
        web.setWebChromeClient(new WebChromeClient() {
            @Override public void onProgressChanged(WebView view, int value) {
                progress.setProgress(value);
                progress.setVisibility(value == 100 ? View.GONE : View.VISIBLE);
            }
        });
        web.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                if (!request.isForMainFrame()) return !UrlPolicy.owned(request.getUrl().toString());
                String url = request.getUrl().toString();
                if (UrlPolicy.internal(url)) return false;
                if (UrlPolicy.external(url)) openBrowser(url);
                return true;
            }
            @Override public void onPageFinished(WebView view, String url) {
                CookieManager.getInstance().flush();
            }
            @Override public void onReceivedError(WebView view, WebResourceRequest request, WebResourceError error) {
                if (request.isForMainFrame()) showError("تعذر الاتصال بالمنصة. تحقق من الإنترنت ثم أعد المحاولة.");
            }
            @Override public void onReceivedHttpError(WebView view, WebResourceRequest request, WebResourceResponse error) {
                if (request.isForMainFrame() && error.getStatusCode() >= 400) showError("الخادم غير متاح حاليًا. أعد المحاولة بعد قليل.");
            }
            @Override public void onReceivedSslError(WebView view, SslErrorHandler callback, SslError error) {
                callback.cancel();
                showError("تعذر التحقق من الاتصال الآمن. تحقق من تاريخ الهاتف واتصاله.");
            }
            @Override public boolean onRenderProcessGone(WebView view, RenderProcessGoneDetail detail) {
                root.removeAllViews();
                view.destroy();
                createWebView();
                return true;
            }
        });
        web.setDownloadListener((url, agent, disposition, mime, size) -> exportBlob(url, disposition));
        web.loadUrl(UrlPolicy.HOME);
    }

    private void openBrowser(String url) {
        try { startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(url))); }
        catch (Exception e) { toast("لا يوجد متصفح لفتح الرابط."); }
    }
    private void showError(String message) {
        if (errorOverlay != null) root.removeView(errorOverlay);
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setBackgroundColor(BACKGROUND);
        box.setPadding(32, 32, 32, 32);
        TextView text = new TextView(this);
        text.setText(message);
        text.setTextColor(Color.WHITE);
        text.setTextSize(18);
        text.setGravity(Gravity.CENTER);
        box.addView(text);
        Button retry = new Button(this);
        retry.setText("إعادة المحاولة");
        retry.setOnClickListener(v -> { root.removeView(errorOverlay); errorOverlay = null; web.loadUrl(UrlPolicy.HOME); });
        box.addView(retry);
        Button browser = new Button(this);
        browser.setText("فتح المنصة في المتصفح");
        browser.setOnClickListener(v -> openBrowser(UrlPolicy.HOME));
        box.addView(browser);
        errorOverlay = box;
        root.addView(box, new FrameLayout.LayoutParams(-1, -1));
    }

    /** Export only app-created blobs through the system save dialog; no JavaScript bridge. */
    private void exportBlob(String url, String disposition) {
        if (exporting || pendingExport != null || !UrlPolicy.internal(web.getUrl()) ||
            !url.startsWith("blob:https://irtiqaa.freemyip.com/")) return;
        exporting = true;
        String property = "__irtiqaaExport" + UUID.randomUUID().toString().replace("-", "");
        String prop = JSONObject.quote(property);
        String script = "window[" + prop + "]={pending:true};fetch(" + JSONObject.quote(url) + ")"
            + ".then(r=>r.blob()).then(b=>{if(b.size>" + MAX_EXPORT + ")throw Error();"
            + "let f=new FileReader();f.onload=()=>window[" + prop + "]={data:f.result};"
            + "f.onerror=()=>window[" + prop + "]={error:true};f.readAsDataURL(b);})"
            + ".catch(()=>window[" + prop + "]={error:true});";
        web.evaluateJavascript(script, ignored -> pollExport(property, disposition, 0));
    }
    private void pollExport(String property, String disposition, int attempt) {
        if (isFinishing() || web == null || !UrlPolicy.internal(web.getUrl())) { exporting = false; return; }
        web.evaluateJavascript("JSON.stringify(window[" + JSONObject.quote(property) + "])", raw -> {
            try {
                Object decoded = new JSONTokener(raw).nextValue();
                JSONObject result = new JSONObject((String) decoded);
                if (result.optBoolean("pending") && attempt < 100) {
                    handler.postDelayed(() -> pollExport(property, disposition, attempt + 1), 100);
                    return;
                }
                web.evaluateJavascript("delete window[" + JSONObject.quote(property) + "]", null);
                String data = result.getString("data");
                if (data.length() > MAX_EXPORT * 2 || !data.startsWith("data:") || !data.contains(";base64,")) throw new IllegalArgumentException();
                pendingExport = Base64.decode(data.substring(data.indexOf(',') + 1), Base64.DEFAULT);
                if (pendingExport.length > MAX_EXPORT) throw new IllegalArgumentException();
                String name = "irtiqaa-chat.json";
                if (data.startsWith("data:text/markdown") ||
                    (disposition != null && disposition.toLowerCase(Locale.ROOT).contains(".md"))) name = "irtiqaa-chat.md";
                Intent save = new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                    .setType(name.endsWith(".md") ? "text/markdown" : "application/json")
                    .putExtra(Intent.EXTRA_TITLE, name);
                startActivityForResult(save, EXPORT_REQUEST);
            } catch (Exception e) { pendingExport = null; toast("تعذر تصدير الملف. يمكنك التصدير من متصفح الهاتف."); }
            exporting = false;
        });
    }
    @Override protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode != EXPORT_REQUEST) return;
        try {
            if (resultCode == RESULT_OK && data != null && data.getData() != null && pendingExport != null) {
                try (OutputStream out = getContentResolver().openOutputStream(data.getData())) {
                    if (out == null) throw new IllegalStateException();
                    out.write(pendingExport);
                }
                toast("تم حفظ الملف.");
            }
        } catch (Exception e) { toast("تعذر حفظ الملف."); }
        finally { pendingExport = null; }
    }
    private void toast(String message) { Toast.makeText(this, message, Toast.LENGTH_LONG).show(); }
    private void navigateBack() { if (web != null && web.canGoBack()) web.goBack(); else finish(); }
    // Legacy devices use this callback; API33+ uses the dispatcher registered in onCreate.
    @SuppressLint("GestureBackNavigation")
    @SuppressWarnings("deprecation") @Override public void onBackPressed() { navigateBack(); }
    @Override protected void onPause() { CookieManager.getInstance().flush(); if (web != null) web.onPause(); super.onPause(); }
    @Override protected void onResume() { super.onResume(); if (web != null) web.onResume(); }
    @Override protected void onDestroy() {
        handler.removeCallbacksAndMessages(null);
        pendingExport = null;
        if (web != null) { root.removeView(web); web.destroy(); web = null; }
        super.onDestroy();
    }
}
