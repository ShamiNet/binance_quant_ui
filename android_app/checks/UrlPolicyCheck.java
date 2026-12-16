import com.irtiqaa.quant.UrlPolicy;
public final class UrlPolicyCheck {
    public static void main(String[] args) {
        check(UrlPolicy.internal(UrlPolicy.HOME), "home");
        check(UrlPolicy.internal(UrlPolicy.HOME + "#route"), "app route");
        for (String url : new String[]{"http://irtiqaa.freemyip.com/quant-app/",
                "https://irtiqaa.freemyip.com.evil.test/quant-app/", "https://evil@irtiqaa.freemyip.com/quant-app/",
                "https://irtiqaa.freemyip.com:8443/quant-app/", "file:///etc/passwd", "javascript:alert(1)",
                "intent://evil", "https://irtiqaa.freemyip.com/quant-app/../other", "https://example.com/",
                "https://irtiqaa.freemyip.com/quant-app/%2e%2e/other",
                "https://irtiqaa.freemyip.com/quant-app/%2f..%2fother"}) {
            check(!UrlPolicy.internal(url), "rejected navigation");
        }
        check(UrlPolicy.external("https://example.com/source"), "external HTTPS source");
        check(!UrlPolicy.external("intent://evil"), "reject intent scheme");
        check(!UrlPolicy.external("https://user:password@example.com/"), "reject URL credentials");
        System.out.println("URL navigation security checks passed.");
    }
    private static void check(boolean value, String label) {
        if (!value) throw new AssertionError(label);
    }
}
