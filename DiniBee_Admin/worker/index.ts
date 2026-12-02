/// <reference types="@cloudflare/workers-types" />
/** Cloudflare Worker entry point for the vinext-starter template. */
import { handleImageOptimization, DEFAULT_DEVICE_SIZES, DEFAULT_IMAGE_SIZES } from "vinext/server/image-optimization";
import handler from "vinext/server/app-router-entry";

interface Env {
  ASSETS: Fetcher;
  DB: D1Database;
  IMAGES: {
    input(stream: ReadableStream): {
      transform(options: Record<string, unknown>): {
        output(options: { format: string; quality: number }): Promise<{ response(): Response }>;
      };
    };
  };
}

interface ExecutionContext {
  waitUntil(promise: Promise<unknown>): void;
  passThroughOnException(): void;
}

function renderGroupBookingHtml(code: string, fullUrl: string): string {
  const safeCode = (code || "").trim().toUpperCase().replace(/[^A-Z0-9_-]/g, "");
  const playStoreUrl = "https://play.google.com/store/apps/details?id=tech.dinibee.customer";
  const intentUrl = safeCode
    ? `intent://group-booking/join?code=${encodeURIComponent(safeCode)}#Intent;scheme=dinibee;package=tech.dinibee.customer;S.browser_fallback_url=${encodeURIComponent(playStoreUrl)};end;`
    : playStoreUrl;
  const directScheme = safeCode
    ? `dinibee://group-booking/join?code=${encodeURIComponent(safeCode)}`
    : `dinibee://`;

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>Join DiniBee Group Booking</title>
  <meta name="description" content="You've been invited to join a dining group on DiniBee! Open the app to view the menu, reserve your seat, and join the party." />

  <!-- OpenGraph Metadata for WhatsApp / Telegram / Facebook / iMessage -->
  <meta property="og:type" content="website" />
  <meta property="og:site_name" content="DiniBee" />
  <meta property="og:title" content="Join DiniBee Group Booking" />
  <meta property="og:description" content="You've been invited to join a dining group on DiniBee! Open the app to view the menu, reserve your seat, and join the party." />
  <meta property="og:url" content="${fullUrl}" />
  <meta property="og:image" content="http://localhost:3000/dinibee-logo.png" />
  <meta property="og:image:width" content="512" />
  <meta property="og:image:height" content="512" />

  <!-- Twitter Metadata -->
  <meta name="twitter:card" content="summary_large_image" />
  <meta name="twitter:site" content="@DiniBeeApp" />
  <meta name="twitter:title" content="Join DiniBee Group Booking" />
  <meta name="twitter:description" content="You've been invited to join a dining group on DiniBee! Open the app to view the menu, reserve your seat, and join the party." />
  <meta name="twitter:image" content="http://localhost:3000/dinibee-logo.png" />

  <link rel="icon" type="image/png" href="/dinibee-favicon.png" />

  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
      background: linear-gradient(135deg, #FFFBEB 0%, #FEF3C7 50%, #FDE68A 100%);
      color: #1F2937;
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 16px;
    }
    .card {
      background: #FFFFFF;
      max-width: 440px;
      width: 100%;
      border-radius: 28px;
      padding: 32px 24px;
      box-shadow: 0 20px 40px -15px rgba(217, 119, 6, 0.25), 0 0 0 1px rgba(245, 158, 11, 0.15);
      text-align: center;
    }
    .badge-icon {
      width: 64px;
      height: 64px;
      background: #F59E0B;
      border-radius: 20px;
      display: inline-flex;
      align-items: center;
      justify-content: center;
      font-size: 32px;
      box-shadow: 0 8px 16px -4px rgba(245, 158, 11, 0.4);
      margin-bottom: 20px;
    }
    h1 {
      font-size: 24px;
      font-weight: 900;
      color: #111827;
      margin-bottom: 6px;
      letter-spacing: -0.5px;
    }
    .subtitle {
      font-size: 14px;
      color: #4B5563;
      margin-bottom: 22px;
      line-height: 1.4;
    }
    .brand-highlight {
      color: #D97706;
      font-weight: 700;
    }
    .details-box {
      background: #FFFBEB;
      border: 1px solid #FDE68A;
      border-radius: 18px;
      padding: 16px;
      text-align: left;
      margin-bottom: 20px;
    }
    .label {
      font-size: 11px;
      font-weight: 700;
      color: #92400E;
      text-transform: uppercase;
      letter-spacing: 0.5px;
      margin-bottom: 2px;
    }
    .val-main {
      font-size: 16px;
      font-weight: 800;
      color: #111827;
      margin-bottom: 4px;
    }
    .val-sub {
      font-size: 12px;
      color: #6B7280;
      margin-bottom: 12px;
    }
    .row {
      display: flex;
      justify-content: space-between;
      align-items: center;
      padding-top: 10px;
      border-top: 1px solid #FEF3C7;
      font-size: 13px;
    }
    .code-box {
      background: #F9FAFB;
      border: 1px solid #E5E7EB;
      border-radius: 16px;
      padding: 12px;
      margin-bottom: 24px;
    }
    .code-label {
      font-size: 10px;
      font-weight: 700;
      color: #6B7280;
      text-transform: uppercase;
      letter-spacing: 0.5px;
      margin-bottom: 2px;
    }
    .code-val {
      font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
      font-size: 14px;
      font-weight: 800;
      color: #111827;
      word-break: break-all;
    }
    .btn-primary {
      display: block;
      width: 100%;
      background: #F59E0B;
      color: #111827;
      font-size: 15px;
      font-weight: 800;
      padding: 15px 20px;
      border-radius: 18px;
      text-decoration: none;
      box-shadow: 0 4px 12px rgba(245, 158, 11, 0.35);
      border: none;
      cursor: pointer;
      margin-bottom: 12px;
      transition: all 0.15s ease;
    }
    .btn-primary:active {
      transform: scale(0.98);
      background: #D97706;
    }
    .btn-secondary {
      display: block;
      width: 100%;
      background: #111827;
      color: #FFFFFF;
      font-size: 13px;
      font-weight: 600;
      padding: 13px 18px;
      border-radius: 18px;
      text-decoration: none;
      box-shadow: 0 2px 8px rgba(0, 0, 0, 0.15);
      border: none;
      cursor: pointer;
      transition: all 0.15s ease;
    }
    .btn-secondary:active {
      transform: scale(0.98);
      background: #1F2937;
    }
    .footer {
      margin-top: 24px;
      padding-top: 16px;
      border-top: 1px solid #F3F4F6;
      font-size: 11px;
      color: #9CA3AF;
    }
  </style>

  <script>
    var inviteCode = "${safeCode}";
    var intentUrl = "${intentUrl}";
    var directScheme = "${directScheme}";
    var playStoreUrl = "${playStoreUrl}";

    if (!inviteCode) {
      try {
        var p = new URLSearchParams(window.location.search);
        var c = p.get('code') || p.get('inviteCode') || '';
        if (!c && window.location.hash.includes('code=')) {
          var s = window.location.hash.split('code=');
          if (s[1]) c = s[1].split('&')[0];
        }
        inviteCode = (c || '').trim().toUpperCase();
      } catch(e) {}
    }

    function openApp() {
      var isAndroid = /Android/i.test(navigator.userAgent);
      if (isAndroid) {
        window.location.href = intentUrl;
      } else {
        window.location.href = directScheme;
        setTimeout(function() {
          window.location.href = playStoreUrl;
        }, 1500);
      }
    }

    // Auto-launch customer app on mobile
    (function autoLaunch() {
      if (!inviteCode) return;
      var isAndroid = /Android/i.test(navigator.userAgent);
      var isIOS = /iPhone|iPad|iPod/i.test(navigator.userAgent);
      if (isAndroid) {
        window.location.href = intentUrl;
      } else if (isIOS) {
        window.location.href = directScheme;
      }
    })();

    // Fetch dynamic reservation details
    if (inviteCode) {
      fetch('http://localhost:8080/api/v1/customer/group-bookings/invite/' + encodeURIComponent(inviteCode))
        .then(function(r) { return r.json(); })
        .then(function(res) {
          if (res && res.data) {
            var d = res.data;
            if (d.restaurantName) {
              document.getElementById('restName').textContent = d.restaurantName;
            }
            if (d.restaurantAddress) {
              document.getElementById('restAddr').textContent = d.restaurantAddress;
            }
            if (d.hostName) {
              document.getElementById('hostName').textContent = d.hostName;
            }
            var joined = d.joinedCount || 1;
            var total = d.guestCount || 4;
            document.getElementById('partyCount').textContent = joined + ' / ' + total + ' Joined';
            document.getElementById('detailsSection').style.display = 'block';
          }
        })
        .catch(function() {});
    }
  </script>
</head>
<body>
  <div class="card">
    <div class="badge-icon">🐝</div>
    <h1>Group Dining Invitation</h1>
    <p class="subtitle">You have been invited to join a dining reservation on <span class="brand-highlight">DiniBee</span>!</p>

    <div id="detailsSection" class="details-box" style="display: none;">
      <div class="label">Restaurant</div>
      <div id="restName" class="val-main">DiniBee Partner Restaurant</div>
      <div id="restAddr" class="val-sub">Table Reservation</div>

      <div class="label" style="margin-top: 8px;">Host</div>
      <div id="hostName" class="val-main" style="color: #92400E; font-size: 14px;">Party Host</div>

      <div class="row">
        <span style="color: #6B7280; font-weight: 500;">Party Capacity:</span>
        <span id="partyCount" style="color: #78350F; font-weight: 800;">1 / 4 Joined</span>
      </div>
    </div>

    ${safeCode ? `
    <div class="code-box">
      <div class="code-label">Invitation Code</div>
      <div class="code-val">${safeCode}</div>
    </div>` : ''}

    <button type="button" class="btn-primary" onclick="openApp()">
      Open in DiniBee App
    </button>

    <a href="${playStoreUrl}" target="_blank" rel="noopener noreferrer" class="btn-secondary">
      Download DiniBee App on Google Play Store
    </a>

    <div class="footer">
      DiniBee • Live Table Reservations & Dining
    </div>
  </div>
</body>
</html>`;
}

const worker = {
  async fetch(request: Request, env: Env, ctx: ExecutionContext): Promise<Response> {
    const url = new URL(request.url);

    // 1. Group booking invitation link interceptor
    // Serves dedicated consumer OpenGraph preview metadata (never Admin Panel)
    // and automatically deep-links to the DiniBee Customer app on mobile.
    if (url.pathname.startsWith("/group-booking")) {
      const code = url.searchParams.get("code") || url.searchParams.get("inviteCode") || "";
      const html = renderGroupBookingHtml(code, request.url);
      return new Response(html, {
        status: 200,
        headers: {
          "content-type": "text/html; charset=utf-8",
          "cache-control": "public, max-age=60, s-maxage=300",
        },
      });
    }

    // 2. Android App Links verification support
    if (url.pathname === "/.well-known/assetlinks.json") {
      const assetlinks = [
        {
          relation: ["delegate_permission/common.handle_all_urls"],
          target: {
            namespace: "android_app",
            package_name: "tech.dinibee.customer",
            sha256_cert_fingerprints: [],
          },
        },
      ];
      return new Response(JSON.stringify(assetlinks, null, 2), {
        status: 200,
        headers: {
          "content-type": "application/json",
          "cache-control": "public, max-age=86400",
        },
      });
    }

    // 3. Image optimization
    if (url.pathname === "/_vinext/image") {
      const allowedWidths = [...DEFAULT_DEVICE_SIZES, ...DEFAULT_IMAGE_SIZES];
      return handleImageOptimization(request, {
        fetchAsset: (path) => env.ASSETS.fetch(new Request(new URL(path, request.url))),
        transformImage: async (body, { width, format, quality }) => {
          const result = await env.IMAGES.input(body).transform(width > 0 ? { width } : {}).output({ format, quality });
          return result.response();
        },
      }, allowedWidths);
    }

    return handler.fetch(request, env, ctx);
  },
};

export default worker;
