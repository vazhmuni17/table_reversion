package com.bookeat.reservation.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

public class CorporateNegotiationResponses {

    public record CorporateBookingDetails(
            UUID id,
            String bookingNumber,
            UUID customerId,
            String customerName,
            UUID restaurantId,
            String restaurantName,
            String restaurantAddress,
            String restaurantPhone,
            String companyName,
            String contactPerson,
            String contactEmail,
            String contactPhone,
            String eventType,
            LocalDate eventDate,
            LocalTime startTime,
            int guestCount,
            BigDecimal estimatedBudget,
            String additionalRequirements,
            String status,
            String changeRequestNotes,
            String rejectionReason,
            BigDecimal advancePaidAmount,
            String paymentReference,
            Instant createdAt,
            Instant updatedAt,
            QuotationDetails currentQuotation,
            List<QuotationDetails> quotationHistory
    ) {}

    public record QuotationDetails(
            UUID id,
            UUID bookingRequestId,
            int versionNumber,
            BigDecimal perPersonPrice,
            BigDecimal subtotal,
            BigDecimal taxPercent,
            BigDecimal taxAmount,
            BigDecimal additionalCharges,
            String additionalChargesNotes,
            BigDecimal discountAmount,
            BigDecimal totalAmount,
            BigDecimal advanceAmount,
            String termsAndConditions,
            String status,
            Instant createdAt,
            List<QuotationItemDetails> items
    ) {}

    public record QuotationItemDetails(
            UUID id,
            UUID menuItemId,
            String itemName,
            String category,
            int quantity,
            BigDecimal unitPrice,
            BigDecimal totalPrice,
            String notes
    ) {}

    public record CorporatePaymentOrder(
            UUID bookingId,
            String bookingNumber,
            String publicKey,
            String orderId,
            BigDecimal amount,
            String currency,
            String companyName
    ) {}
}
