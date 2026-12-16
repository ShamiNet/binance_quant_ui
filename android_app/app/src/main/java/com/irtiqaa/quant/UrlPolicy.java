package com.irtiqaa.quant;

import java.net.URI;

/** Only the owned HTTPS app can navigate inside the authenticated WebView. */
public final class UrlPolicy {
    public static final String HOME = "https://irtiqaa.freemyip.com/quant-app/";
    private UrlPolicy() {}
    public static boolean owned(String value) {
        try {
            URI u = new URI(value);
            return "https".equalsIgnoreCase(u.getScheme())
                && "irtiqaa.freemyip.com".equalsIgnoreCase(u.getHost())
                && u.getRawUserInfo() == null && (u.getPort() == -1 || u.getPort() == 443);
        } catch (Exception e) { return false; }
    }
    public static boolean internal(String value) {
        if (!owned(value)) return false;
        try {
            String decoded = URI.create(value).getPath();
            if (decoded == null || decoded.indexOf('\\') >= 0 || decoded.indexOf('\0') >= 0) return false;
            String path = new URI(null, null, decoded, null).normalize().getPath();
            return "/quant-app".equals(path) || path.startsWith("/quant-app/");
        } catch (Exception e) { return false; }
    }
    public static boolean external(String value) {
        try {
            URI u = new URI(value);
            return "https".equalsIgnoreCase(u.getScheme()) && u.getHost() != null
                && u.getRawUserInfo() == null;
        } catch (Exception e) { return false; }
    }
}
