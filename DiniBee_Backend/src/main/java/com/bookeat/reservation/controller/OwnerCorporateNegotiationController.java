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
@RequestMapping("/api/v1/owner/restaurants/{restaurantId}/corporate-negotiations")
@PreAuthorize("hasRole('OWNER')")
@SecurityRequirement(name = "bearerAuth")
@Tag(name = "Restaurant Partner Corporate Booking Negotiations")
public class OwnerCorporateNegotiationController {

    private final CorporateNegotiationService service;

    @GetMapping
    @Operation(summary = "List incoming corporate booking requests for restaurant")
    public ApiResponse<PageResponse<CorporateBookingDetails>> list(
            @AuthenticationPrincipal AppPrincipal p,
            @PathVariable UUID restaurantId,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return ApiResponse.ok("Corporate bookings loaded", service.listOwnerRequests(p.userId(), restaurantId, page, size));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Get corporate booking request and event details")
    public ApiResponse<CorporateBookingDetails> get(
            @AuthenticationPrincipal AppPrincipal p,
            @PathVariable UUID restaurantId,
            @PathVariable UUID id) {
        return ApiResponse.ok("Corporate booking loaded", service.getOwnerRequest(p.userId(), restaurantId, id));
    }

    @PostMapping("/quotations")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Send initial or revised quotation to corporate customer")
    public ApiResponse<CorporateBookingDetails> sendQuotation(
            @AuthenticationPrincipal AppPrincipal p,
            @PathVariable UUID restaurantId,
            @Valid @RequestBody CreateQuotation req) {
        return ApiResponse.ok("Quotation sent to customer", service.ownerCreateOrReviseQuotation(p.userId(), restaurantId, req));
    }

    @PutMapping("/{id}/status")
    @Operation(summary = "Update corporate booking status (SEATED, COMPLETED, CANCELLED)")
    public ApiResponse<CorporateBookingDetails> updateStatus(
            @AuthenticationPrincipal AppPrincipal p,
            @PathVariable UUID restaurantId,
            @PathVariable UUID id,
            @Valid @RequestBody UpdateStatus req) {
        return ApiResponse.ok("Booking status updated", service.ownerUpdateBookingStatus(p.userId(), restaurantId, id, req));
    }
}
