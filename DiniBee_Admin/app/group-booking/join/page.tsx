import type { Metadata } from "next";
import { Suspense } from "react";
import ClientJoinView from "./client-join-view";

export const metadata: Metadata = {
  title: "Join DiniBee Group Booking",
  description: "You've been invited to join a dining group on DiniBee! Reserve your seat, view the menu, and join the party.",
  openGraph: {
    title: "Join DiniBee Group Booking",
    description: "You've been invited to join a dining group on DiniBee! Reserve your seat, view the menu, and join the party.",
    url: "http://localhost:3000/group-booking/join",
    siteName: "DiniBee",
    images: [{ url: "/dinibee-favicon.png" }],
  },
};

export default function GroupBookingJoinPage() {
  return (
    <Suspense fallback={<div className="flex min-h-screen items-center justify-center font-sans text-gray-500">Loading invitation...</div>}>
      <ClientJoinView />
    </Suspense>
  );
}
