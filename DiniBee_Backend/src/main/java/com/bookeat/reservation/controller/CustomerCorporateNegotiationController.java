package com.bookeat.reservation.controller;

import com.bookeat.common.response.ApiResponse;
import com.bookeat.common.response.PageResponse;
import com.bookeat.reservation.dto.CorporateNegotiationRequests.*;
import com.bookeat.reservation.dto.CorporateNegotiationResponses.*;
import com.bookeat.reservation.service.CorporateNegotiationService;
import com.bookeat.security.AppPrincipal;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequiredArgsConstructor
@RequestMapping("/api/v1/customer/corporate-negotiations")
@PreAuthorize("hasRole('CUSTOMER')")
@SecurityRequirement(name = "bearerAuth")
@Tag(name = "Customer Corporate Booking Negotiations")
public class CustomerCorporateNegotiationController {

    private final CorporateNegotiationService service;

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Submit corporate booking request directly to restaurant")
    public ApiResponse<CorporateBookingDetails> create(
            @AuthenticationPrincipal AppPrincipal p,
            @Valid @RequestBody CreateBookingRequest req) {
        return ApiResponse.ok("Corporate booking request submitted", service.createCustomerRequest(p.userId(), req));
    }

    @GetMapping
    @Operation(summary = "List customer's corporate booking requests")
    public ApiResponse<PageResponse<CorporateBookingDetails>> list(
            @AuthenticationPrincipal AppPrincipal p,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return ApiResponse.ok("Corporate bookings loaded", service.listCustomerRequests(p.userId(), page, size));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Get corporate booking request and quotation history")
    public ApiResponse<CorporateBookingDetails> get(
            @AuthenticationPrincipal AppPrincipal p,
            @PathVariable UUID id) {
        return ApiResponse.ok("Corporate booking loaded", service.getCustomerRequest(p.userId(), id));
    }

    @PutMapping("/{id}/request-changes")
    @Operation(summary = "Request quotation changes with notes to restaurant")
    public ApiResponse<CorporateBookingDetails> requestChanges(
            @AuthenticationPrincipal AppPrincipal p,
            @PathVariable UUID id,
            @Valid @RequestBody RequestChanges req) {
        return ApiResponse.ok("Changes requested from restaurant", service.customerRequestChanges(p.userId(), id, req));
    }

    @PutMapping("/{id}/reject")
    @Operation(summary = "Reject restaurant quotation")
    public ApiResponse<CorporateBookingDetails> reject(
            @AuthenticationPrincipal AppPrincipal p,
            @PathVariable UUID id,
            @Valid @RequestBody Reject req) {
        return ApiResponse.ok("Quotation rejected", service.customerRejectQuotation(p.userId(), id, req));
    }

    @PostMapping("/{id}/create-payment-order")
    @Operation(summary = "Create live Razorpay order for corporate quotation advance deposit")
    public ApiResponse<CorporatePaymentOrder> createPaymentOrder(
            @AuthenticationPrincipal AppPrincipal p,
            @PathVariable UUID id) {
        return ApiResponse.ok("Payment order created", service.createCustomerPaymentOrder(p.userId(), id));
    }

    @PostMapping("/{id}/advance-payment")
    @Operation(summary = "Accept quotation and pay advance deposit to confirm booking")
    public ApiResponse<CorporateBookingDetails> acceptAndPay(
            @AuthenticationPrincipal AppPrincipal p,
            @PathVariable UUID id,
            @Valid @RequestBody AdvancePayment req) {
        return ApiResponse.ok("Quotation accepted and booking confirmed", service.customerAcceptAndPayAdvance(p.userId(), id, req));
    }
}
