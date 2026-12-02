package com.bookeat.reservation.dto;

import jakarta.validation.constraints.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

public class CorporateNegotiationRequests {

    public record CreateBookingRequest(
            @NotNull UUID restaurantId,
            @NotBlank @Size(max = 150) String companyName,
            @NotBlank @Size(max = 100) String contactPerson,
            @NotBlank @Email @Size(max = 150) String contactEmail,
            @NotBlank @Size(max = 30) String contactPhone,
            @NotBlank @Size(max = 50) String eventType,
            @NotNull LocalDate eventDate,
            @NotNull LocalTime startTime,
            @Min(1) int guestCount,
            BigDecimal estimatedBudget,
            String additionalRequirements
    ) {}

    public record CreateQuotation(
            @NotNull UUID bookingRequestId,
            BigDecimal perPersonPrice,
            @NotNull BigDecimal subtotal,
            BigDecimal taxPercent,
            BigDecimal taxAmount,
            BigDecimal additionalCharges,
            String additionalChargesNotes,
            BigDecimal discountAmount,
            @NotNull BigDecimal totalAmount,
            @NotNull BigDecimal advanceAmount,
            String termsAndConditions,
            List<QuotationItemInput> items
    ) {}

    public record QuotationItemInput(
            UUID menuItemId,
            @NotBlank String itemName,
            String category,
            @Min(1) int quantity,
            @NotNull BigDecimal unitPrice,
            @NotNull BigDecimal totalPrice,
            String notes
    ) {}

    public record RequestChanges(
            @NotBlank String notes
    ) {}

    public record Reject(
            @NotBlank String reason
    ) {}

    public record AdvancePayment(
            @NotBlank String paymentReference,
            @NotNull BigDecimal amount,
            String gatewayPaymentId,
            String signature,
            String orderId
    ) {
        public AdvancePayment(String paymentReference, BigDecimal amount) {
            this(paymentReference, amount, null, null, null);
        }
    }

    public record UpdateStatus(
            @NotBlank String status
    ) {}
}
