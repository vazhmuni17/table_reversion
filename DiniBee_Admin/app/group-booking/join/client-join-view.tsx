"use client";

import { useEffect, useState } from "react";

interface InviteDetails {
  groupBookingId?: string;
  restaurantName?: string;
  restaurantAddress?: string;
  hostName?: string;
  guestCount?: number;
  joinedCount?: number;
  pendingCount?: number;
  isFull?: boolean;
  date?: string;
  time?: string;
  members?: string[];
}

function extractInviteCode(): string {
  if (typeof window === "undefined") return "";
  const searchParams = new URLSearchParams(window.location.search);
  let code = searchParams.get("code") || searchParams.get("inviteCode") || "";
  if (!code && window.location.hash.includes("code=")) {
    const parts = window.location.hash.split("code=");
    if (parts[1]) code = parts[1].split("&")[0];
  }
  return (code || "").trim().toUpperCase();
}

export default function ClientJoinView() {
  const [code, setCode] = useState<string>("");
  const [details, setDetails] = useState<InviteDetails | null>(null);
  const [loading, setLoading] = useState<boolean>(false);

  useEffect(() => {
    const inviteCode = extractInviteCode();
    setCode(inviteCode);

    if (inviteCode) {
      setLoading(true);
      const apiBase = (process.env.NEXT_PUBLIC_API_BASE_URL ?? "http://localhost:8080/api/v1").replace(/\/$/, "");
      fetch(`${apiBase}/customer/group-bookings/invite/${encodeURIComponent(inviteCode)}`)
        .then((r) => r.json())
        .then((res) => {
          if (res?.data) {
            setDetails(res.data);
          }
        })
        .catch(() => {})
        .finally(() => setLoading(false));

      // On mobile devices, attempt to automatically open the installed DiniBee Customer app
      const isAndroid = /android/i.test(navigator.userAgent);
      const isIOS = /iphone|ipad|ipod/i.test(navigator.userAgent);
      const playStore = "https://play.google.com/store/apps/details?id=tech.dinibee.customer";

      if (isAndroid) {
        window.location.href = `intent://group-booking/join?code=${encodeURIComponent(inviteCode)}#Intent;scheme=dinibee;package=tech.dinibee.customer;S.browser_fallback_url=${encodeURIComponent(playStore)};end;`;
      } else if (isIOS) {
        window.location.href = `dinibee://group-booking/join?code=${encodeURIComponent(inviteCode)}`;
      }
    }
  }, []);

  const playStoreLink = "https://play.google.com/store/apps/details?id=tech.dinibee.customer";
  const intentLink = `intent://group-booking/join?code=${encodeURIComponent(code || "")}#Intent;scheme=dinibee;package=tech.dinibee.customer;S.browser_fallback_url=${encodeURIComponent(playStoreLink)};end;`;
  const directSchemeLink = `dinibee://group-booking/join?code=${encodeURIComponent(code || "")}`;

  const handleOpenApp = () => {
    if (typeof window === "undefined") return;
    const isAndroid = /android/i.test(navigator.userAgent);
    if (isAndroid) {
      window.location.href = intentLink;
    } else {
      window.location.href = directSchemeLink;
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-b from-amber-50 to-orange-100 flex items-center justify-center p-4 font-sans">
      <div className="max-w-md w-full bg-white rounded-3xl shadow-xl overflow-hidden border border-amber-200 text-center p-8">
        <div className="mx-auto w-16 h-16 bg-amber-400 rounded-2xl flex items-center justify-center shadow-md mb-5 text-3xl">
          🐝
        </div>

        <h1 className="text-2xl font-black text-gray-900 mb-1">
          Group Dining Invitation
        </h1>
        <p className="text-sm text-gray-600 mb-5">
          You have been invited to join a dining reservation on <span className="font-bold text-amber-600">DiniBee</span>!
        </p>

        {details && (
          <div className="bg-amber-50/70 border border-amber-200 rounded-2xl p-4 mb-5 text-left space-y-2">
            {details.restaurantName && (
              <div>
                <p className="text-xs text-gray-500 uppercase tracking-wider font-semibold">Restaurant</p>
                <p className="text-base font-bold text-gray-900">{details.restaurantName}</p>
                {details.restaurantAddress && (
                  <p className="text-xs text-gray-500">{details.restaurantAddress}</p>
                )}
              </div>
            )}
            {details.hostName && (
              <div className="pt-1">
                <p className="text-xs text-gray-500 uppercase tracking-wider font-semibold">Host</p>
                <p className="text-sm font-semibold text-amber-800">{details.hostName}</p>
              </div>
            )}
            <div className="flex justify-between items-center pt-1 border-t border-amber-100 text-xs">
              <span className="text-gray-600 font-medium">Party Capacity:</span>
              <span className="font-bold text-amber-900">
                {details.joinedCount ?? 1} / {details.guestCount ?? 4} Joined
              </span>
            </div>

            {details.isFull && (
              <div className="mt-2 p-2 bg-red-100 border border-red-300 rounded-xl text-center">
                <p className="text-xs font-bold text-red-700">Group Reservation is Full ({details.guestCount}/{details.guestCount})</p>
              </div>
            )}
          </div>
        )}

        {code && (
          <div className="bg-gray-50 border border-gray-200 rounded-2xl p-3 mb-5">
            <p className="text-[11px] font-semibold text-gray-500 uppercase tracking-wider mb-0.5">Invitation Code</p>
            <p className="text-xs font-mono font-bold text-gray-800 break-all">{code}</p>
          </div>
        )}

        <div className="space-y-3">
          <button
            type="button"
            onClick={handleOpenApp}
            className="w-full inline-flex items-center justify-center bg-amber-500 hover:bg-amber-600 text-gray-950 font-bold py-3.5 px-6 rounded-2xl shadow transition cursor-pointer"
          >
            Open in DiniBee App
          </button>

          <a
            href={playStoreLink}
            target="_blank"
            rel="noopener noreferrer"
            className="w-full inline-flex items-center justify-center bg-gray-900 hover:bg-gray-800 text-white font-medium py-3 px-6 rounded-2xl shadow-sm text-sm transition"
          >
            Download DiniBee App on Google Play Store
          </a>
        </div>

        <div className="mt-8 pt-5 border-t border-gray-100 text-xs text-gray-400">
          DiniBee • Live Table Reservations & Dining
        </div>
      </div>
    </div>
  );
}
