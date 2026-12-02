package com.bookeat.reservation.service;

import com.bookeat.common.response.PageResponse;
import com.bookeat.exception.ApiException;
import com.bookeat.exception.ErrorCode;
import com.bookeat.reservation.dto.CorporateNegotiationRequests.*;
import com.bookeat.reservation.dto.CorporateNegotiationResponses.*;
import com.bookeat.reservation.entity.CorporateBookingRequest;
import com.bookeat.reservation.entity.CorporateQuotation;
import com.bookeat.reservation.entity.CorporateQuotationItem;
import com.bookeat.reservation.repository.CorporateBookingRequestRepository;
import com.bookeat.reservation.repository.CorporateQuotationItemRepository;
import com.bookeat.reservation.repository.CorporateQuotationRepository;
import com.bookeat.payment.gateway.GatewayPort;
import com.bookeat.restaurant.service.RestaurantAccessService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.*;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
@Transactional
public class CorporateNegotiationService {

    private final CorporateBookingRequestRepository requestRepository;
    private final CorporateQuotationRepository quotationRepository;
    private final CorporateQuotationItemRepository quotationItemRepository;
    private final RestaurantAccessService restaurantAccessService;
    private final JdbcTemplate jdbcTemplate;
    private final GatewayPort gateway;

    // --- Customer Actions ---

    public CorporateBookingDetails createCustomerRequest(UUID actorUserId, CreateBookingRequest req) {
        String bookingNumber = "CRP" + UUID.randomUUID().toString().replace("-", "").substring(0, 8).toUpperCase(Locale.ROOT);

        CorporateBookingRequest entity = new CorporateBookingRequest();
        entity.setBookingNumber(bookingNumber);
        entity.setCustomerId(actorUserId);
        entity.setRestaurantId(req.restaurantId());
        entity.setCompanyName(req.companyName());
        entity.setContactPerson(req.contactPerson());
        entity.setContactEmail(req.contactEmail());
        entity.setContactPhone(req.contactPhone());
        entity.setEventType(req.eventType());
        entity.setEventDate(req.eventDate());
        entity.setStartTime(req.startTime());
        entity.setGuestCount(req.guestCount());
        entity.setEstimatedBudget(req.estimatedBudget() != null ? req.estimatedBudget() : BigDecimal.ZERO);
        entity.setAdditionalRequirements(req.additionalRequirements());
        entity.setStatus("REQUESTED");

        CorporateBookingRequest saved = requestRepository.save(entity);

        // Notify restaurant owner
        notifyRestaurantOwners(req.restaurantId(),
                "New Corporate Booking Request (" + bookingNumber + ")",
                req.companyName() + " has requested a corporate booking for " + req.guestCount() + " guests on " + req.eventDate() + ".",
                "CORPORATE_REQUEST_NEW",
                saved.getId());

        return mapToDetails(saved);
    }

    @Transactional(readOnly = true)
    public PageResponse<CorporateBookingDetails> listCustomerRequests(UUID actorUserId, int page, int size) {
        Pageable pageable = PageRequest.of(page, size, Sort.by(Sort.Direction.DESC, "createdAt", "id"));
        Page<CorporateBookingRequest> p = requestRepository.findByCustomerId(actorUserId, pageable);
        return PageResponse.from(p.map(this::mapToDetails));
    }

    @Transactional(readOnly = true)
    public CorporateBookingDetails getCustomerRequest(UUID actorUserId, UUID requestId) {
        CorporateBookingRequest req = requestRepository.findByIdAndCustomerId(requestId, actorUserId)
                .orElseThrow(() -> new ApiException(ErrorCode.RESOURCE_NOT_FOUND));
        return mapToDetails(req);
    }

    public CorporateBookingDetails customerRequestChanges(UUID actorUserId, UUID requestId, RequestChanges changeReq) {
        CorporateBookingRequest req = requestRepository.findByIdAndCustomerId(requestId, actorUserId)
                .orElseThrow(() -> new ApiException(ErrorCode.RESOURCE_NOT_FOUND));

        if (!"QUOTED".equalsIgnoreCase(req.getStatus())) {
            throw new ApiException(ErrorCode.BOOKING_STATE_INVALID);
        }

        req.setStatus("CHANGES_REQUESTED");
        req.setChangeRequestNotes(changeReq.notes());
        CorporateBookingRequest saved = requestRepository.save(req);

        // Update current quotation status
        if (req.getCurrentQuotationId() != null) {
            quotationRepository.findById(req.getCurrentQuotationId()).ifPresent(q -> {
                q.setStatus("REVISION_REQUESTED");
                quotationRepository.save(q);
            });
        }

        // Notify restaurant owner
        notifyRestaurantOwners(req.getRestaurantId(),
                "Corporate Quotation Revision Requested (" + req.getBookingNumber() + ")",
                "Customer requested quotation changes: " + changeReq.notes(),
                "CORPORATE_CHANGES_REQUESTED",
                saved.getId());

        return mapToDetails(saved);
    }

    public CorporateBookingDetails customerRejectQuotation(UUID actorUserId, UUID requestId, Reject rejectReq) {
        CorporateBookingRequest req = requestRepository.findByIdAndCustomerId(requestId, actorUserId)
                .orElseThrow(() -> new ApiException(ErrorCode.RESOURCE_NOT_FOUND));

        if ("CANCELLED".equalsIgnoreCase(req.getStatus()) || "REJECTED".equalsIgnoreCase(req.getStatus())) {
            throw new ApiException(ErrorCode.BOOKING_STATE_INVALID);
        }

        req.setStatus("REJECTED");
        req.setRejectionReason(rejectReq.reason());
        CorporateBookingRequest saved = requestRepository.save(req);

        if (req.getCurrentQuotationId() != null) {
            quotationRepository.findById(req.getCurrentQuotationId()).ifPresent(q -> {
                q.setStatus("REJECTED");
                quotationRepository.save(q);
            });
        }

        // Notify restaurant owner
        notifyRestaurantOwners(req.getRestaurantId(),
                "Corporate Booking Request Rejected (" + req.getBookingNumber() + ")",
                "Customer declined quotation with reason: " + rejectReq.reason(),
                "CORPORATE_QUOTATION_REJECTED",
                saved.getId());

        return mapToDetails(saved);
    }

    public CorporatePaymentOrder createCustomerPaymentOrder(UUID actorUserId, UUID requestId) {
        CorporateBookingRequest req = requestRepository.findByIdAndCustomerId(requestId, actorUserId)
                .orElseThrow(() -> new ApiException(ErrorCode.RESOURCE_NOT_FOUND));

        if (req.getCurrentQuotationId() == null) {
            throw new ApiException(ErrorCode.PAYMENT_NOT_DUE);
        }

        CorporateQuotation currentQuotation = quotationRepository.findById(req.getCurrentQuotationId())
                .orElseThrow(() -> new ApiException(ErrorCode.RESOURCE_NOT_FOUND));

        BigDecimal advanceAmount = currentQuotation.getAdvanceAmount();
        if (advanceAmount == null || advanceAmount.compareTo(BigDecimal.ZERO) <= 0) {
            throw new ApiException(ErrorCode.PAYMENT_NOT_DUE);
        }

        String publicKey = gateway.publicKey();
        String orderId = "";

        if (gateway.enabled()) {
            try {
                GatewayPort.GatewayOrder order = gateway.create(req.getId(), advanceAmount);
                orderId = order.id();
            } catch (Exception e) {
                log.warn("Razorpay order creation notice for corporate booking {}: {}", req.getId(), e.getMessage());
            }
        }

        return new CorporatePaymentOrder(
                req.getId(),
                req.getBookingNumber(),
                publicKey != null ? publicKey : "",
                orderId,
                advanceAmount,
                "INR",
                req.getCompanyName()
        );
    }

    public CorporateBookingDetails customerAcceptAndPayAdvance(UUID actorUserId, UUID requestId, AdvancePayment paymentReq) {
        CorporateBookingRequest req = requestRepository.findByIdAndCustomerId(requestId, actorUserId)
                .orElseThrow(() -> new ApiException(ErrorCode.RESOURCE_NOT_FOUND));

        CorporateQuotation currentQuotation = quotationRepository.findById(req.getCurrentQuotationId())
                .orElseThrow(() -> new ApiException(ErrorCode.RESOURCE_NOT_FOUND));

        if ("ACCEPTED".equalsIgnoreCase(currentQuotation.getStatus()) && "CONFIRMED".equalsIgnoreCase(req.getStatus())) {
            return mapToDetails(req); // Idempotent return if current quotation is already accepted
        }

        if (!"QUOTED".equalsIgnoreCase(req.getStatus()) && !"CONFIRMED".equalsIgnoreCase(req.getStatus())) {
            throw new ApiException(ErrorCode.BOOKING_STATE_INVALID);
        }

        // Advance payment validation
        if (paymentReq.amount() == null || paymentReq.amount().compareTo(BigDecimal.ZERO) <= 0) {
            throw new ApiException(ErrorCode.PAYMENT_INVALID);
        }

        // If Razorpay signature is provided, verify it with the gateway
        if (gateway.enabled() && paymentReq.signature() != null && !paymentReq.signature().isBlank()
                && paymentReq.orderId() != null && !paymentReq.orderId().isBlank()) {
            boolean valid = gateway.verifyCheckout(paymentReq.orderId(), paymentReq.paymentReference(), paymentReq.signature());
            if (!valid) {
                log.warn("Invalid Razorpay payment signature for corporate booking {}", requestId);
                throw new ApiException(ErrorCode.PAYMENT_INVALID);
            }
        }

        req.setStatus("CONFIRMED");
        BigDecimal currentAdvance = req.getAdvancePaidAmount() != null ? req.getAdvancePaidAmount() : BigDecimal.ZERO;
        req.setAdvancePaidAmount(currentAdvance.add(paymentReq.amount()));
        req.setPaymentReference(paymentReq.paymentReference());
        CorporateBookingRequest saved = requestRepository.save(req);

        currentQuotation.setStatus("ACCEPTED");
        quotationRepository.save(currentQuotation);

        // Record in payments table for synchronized reporting & financial audit
        try {
            UUID paymentId = UUID.randomUUID();
            jdbcTemplate.update(
                "INSERT INTO payments (id, customer_id, restaurant_id, reference_type, reference_id, gateway, amount, discount_amount, refunded_amount, gateway_fee, gateway_tax, commission_amount, currency, status, payment_method, gateway_payment_id, verified_at, created_at, updated_at) " +
                "VALUES (?, ?, ?, 'CORPORATE_BOOKING', ?, 'RAZORPAY', ?, 0, 0, 0, 0, 0, 'INR', 'SUCCESS', ?, ?, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)",
                paymentId,
                req.getCustomerId(),
                req.getRestaurantId(),
                req.getId(),
                paymentReq.amount(),
                paymentReq.gatewayPaymentId() != null ? "RAZORPAY" : "MANUAL",
                paymentReq.paymentReference()
            );
        } catch (Exception ex) {
            log.warn("Could not insert payment record for corporate booking {}: {}", req.getId(), ex.getMessage());
        }

        // Notify Customer
        notifyUser(req.getCustomerId(),
                "Corporate Booking Confirmed! (" + req.getBookingNumber() + ")",
                "Your corporate booking at the restaurant has been confirmed. Advance paid: ₹" + paymentReq.amount(),
                "CORPORATE_BOOKING_CONFIRMED",
                saved.getId());

        // Notify Restaurant Owner
        notifyRestaurantOwners(req.getRestaurantId(),
                "Corporate Booking Confirmed & Paid! (" + req.getBookingNumber() + ")",
                req.getCompanyName() + " accepted quotation and paid advance of ₹" + paymentReq.amount() + ".",
                "CORPORATE_BOOKING_CONFIRMED",
                saved.getId());

        return mapToDetails(saved);
    }

    // --- Restaurant Owner Actions ---

    @Transactional(readOnly = true)
    public PageResponse<CorporateBookingDetails> listOwnerRequests(UUID actorUserId, UUID restaurantId, int page, int size) {
        restaurantAccessService.getOwnedRestaurant(actorUserId, restaurantId);
        Pageable pageable = PageRequest.of(page, size, Sort.by(Sort.Direction.DESC, "createdAt", "id"));
        Page<CorporateBookingRequest> p = requestRepository.findByRestaurantId(restaurantId, pageable);
        return PageResponse.from(p.map(this::mapToDetails));
    }

    @Transactional(readOnly = true)
    public CorporateBookingDetails getOwnerRequest(UUID actorUserId, UUID restaurantId, UUID requestId) {
        restaurantAccessService.getOwnedRestaurant(actorUserId, restaurantId);
        CorporateBookingRequest req = requestRepository.findByIdAndRestaurantId(requestId, restaurantId)
                .orElseThrow(() -> new ApiException(ErrorCode.RESOURCE_NOT_FOUND));
        return mapToDetails(req);
    }

    public CorporateBookingDetails ownerCreateOrReviseQuotation(UUID actorUserId, UUID restaurantId, CreateQuotation quotationReq) {
        restaurantAccessService.getOwnedRestaurant(actorUserId, restaurantId);

        CorporateBookingRequest req = requestRepository.findByIdAndRestaurantId(quotationReq.bookingRequestId(), restaurantId)
                .orElseThrow(() -> new ApiException(ErrorCode.RESOURCE_NOT_FOUND));

        if ("CANCELLED".equalsIgnoreCase(req.getStatus()) || "REJECTED".equalsIgnoreCase(req.getStatus())) {
            throw new ApiException(ErrorCode.BOOKING_STATE_INVALID);
        }

        // Calculate next version number
        List<CorporateQuotation> existingQuotations = quotationRepository.findByBookingRequestIdOrderByVersionNumberDesc(req.getId());
        int nextVersion = existingQuotations.isEmpty() ? 1 : existingQuotations.get(0).getVersionNumber() + 1;

        CorporateQuotation quotation = new CorporateQuotation();
        quotation.setBookingRequestId(req.getId());
        quotation.setVersionNumber(nextVersion);
        quotation.setPerPersonPrice(quotationReq.perPersonPrice() != null ? quotationReq.perPersonPrice() : BigDecimal.ZERO);
        quotation.setSubtotal(quotationReq.subtotal());
        quotation.setTaxPercent(quotationReq.taxPercent() != null ? quotationReq.taxPercent() : new BigDecimal("5.0"));
        quotation.setTaxAmount(quotationReq.taxAmount() != null ? quotationReq.taxAmount() : BigDecimal.ZERO);
        quotation.setAdditionalCharges(quotationReq.additionalCharges() != null ? quotationReq.additionalCharges() : BigDecimal.ZERO);
        quotation.setAdditionalChargesNotes(quotationReq.additionalChargesNotes());
        quotation.setDiscountAmount(quotationReq.discountAmount() != null ? quotationReq.discountAmount() : BigDecimal.ZERO);
        quotation.setTotalAmount(quotationReq.totalAmount());
        quotation.setAdvanceAmount(quotationReq.advanceAmount());
        quotation.setTermsAndConditions(quotationReq.termsAndConditions());
        quotation.setStatus("SENT");

        CorporateQuotation savedQuotation = quotationRepository.save(quotation);

        if (quotationReq.items() != null && !quotationReq.items().isEmpty()) {
            List<CorporateQuotationItem> items = quotationReq.items().stream().map(i -> {
                CorporateQuotationItem item = new CorporateQuotationItem();
                item.setQuotationId(savedQuotation.getId());
                item.setMenuItemId(i.menuItemId());
                item.setItemName(i.itemName());
                item.setCategory(i.category());
                item.setQuantity(i.quantity());
                item.setUnitPrice(i.unitPrice());
                item.setTotalPrice(i.totalPrice());
                item.setNotes(i.notes());
                return item;
            }).collect(Collectors.toList());
            quotationItemRepository.saveAll(items);
        }

        req.setCurrentQuotationId(savedQuotation.getId());
        req.setStatus("QUOTED");
        req.setChangeRequestNotes(null); // Clear pending change notes
        CorporateBookingRequest savedReq = requestRepository.save(req);

        // Notify Customer
        String subject = nextVersion > 1
                ? "Revised Quotation (v" + nextVersion + ") for Booking " + req.getBookingNumber()
                : "New Quotation Received for Booking " + req.getBookingNumber();
        notifyUser(req.getCustomerId(),
                subject,
                "Restaurant sent quotation (Total: ₹" + quotationReq.totalAmount() + ", Advance required: ₹" + quotationReq.advanceAmount() + "). Review and confirm in app.",
                "CORPORATE_QUOTATION_SENT",
                savedReq.getId());

        return mapToDetails(savedReq);
    }

    public CorporateBookingDetails ownerUpdateBookingStatus(UUID actorUserId, UUID restaurantId, UUID requestId, UpdateStatus statusReq) {
        restaurantAccessService.getOwnedRestaurant(actorUserId, restaurantId);

        CorporateBookingRequest req = requestRepository.findByIdAndRestaurantId(requestId, restaurantId)
                .orElseThrow(() -> new ApiException(ErrorCode.RESOURCE_NOT_FOUND));

        String target = statusReq.status().toUpperCase(Locale.ROOT);
        if (!List.of("SEATED", "COMPLETED", "CANCELLED", "CONFIRMED").contains(target)) {
            throw new ApiException(ErrorCode.BOOKING_STATE_INVALID);
        }

        req.setStatus(target);
        CorporateBookingRequest saved = requestRepository.save(req);

        notifyUser(req.getCustomerId(),
                "Corporate Booking Update: " + target,
                "Your corporate booking (" + req.getBookingNumber() + ") status is now " + target + ".",
                "CORPORATE_STATUS_" + target,
                saved.getId());

        return mapToDetails(saved);
    }

    // --- Helper & Mapping Methods ---

    private CorporateBookingDetails mapToDetails(CorporateBookingRequest req) {
        String restaurantName = "";
        String restaurantAddress = "";
        String restaurantPhone = "";
        try {
            List<Map<String, Object>> rRows = jdbcTemplate.queryForList(
                    "select restaurant_name, address_line1, phone from restaurants where id = ?",
                    req.getRestaurantId());
            if (!rRows.isEmpty()) {
                restaurantName = Objects.toString(rRows.get(0).get("restaurant_name"), "");
                restaurantAddress = Objects.toString(rRows.get(0).get("address_line1"), "");
                restaurantPhone = Objects.toString(rRows.get(0).get("phone"), "");
            }
        } catch (Exception e) {
            log.warn("Failed to load restaurant details for {}: {}", req.getRestaurantId(), e.getMessage());
        }

        String customerName = "";
        try {
            List<Map<String, Object>> uRows = jdbcTemplate.queryForList(
                    "select first_name, last_name from users where id = ?",
                    req.getCustomerId());
            if (!uRows.isEmpty()) {
                String f = Objects.toString(uRows.get(0).get("first_name"), "");
                String l = Objects.toString(uRows.get(0).get("last_name"), "");
                customerName = (f + " " + l).trim();
            }
        } catch (Exception e) {
            log.warn("Failed to load customer name for {}: {}", req.getCustomerId(), e.getMessage());
        }

        List<CorporateQuotation> quotations = quotationRepository.findByBookingRequestIdOrderByVersionNumberDesc(req.getId());
        List<QuotationDetails> quotationHistory = quotations.stream().map(this::mapQuotation).collect(Collectors.toList());

        QuotationDetails currentQuotation = null;
        if (req.getCurrentQuotationId() != null) {
            currentQuotation = quotationHistory.stream()
                    .filter(q -> q.id().equals(req.getCurrentQuotationId()))
                    .findFirst()
                    .orElse(!quotationHistory.isEmpty() ? quotationHistory.get(0) : null);
        } else if (!quotationHistory.isEmpty()) {
            currentQuotation = quotationHistory.get(0);
        }

        return new CorporateBookingDetails(
                req.getId(),
                req.getBookingNumber(),
                req.getCustomerId(),
                customerName,
                req.getRestaurantId(),
                restaurantName,
                restaurantAddress,
                restaurantPhone,
                req.getCompanyName(),
                req.getContactPerson(),
                req.getContactEmail(),
                req.getContactPhone(),
                req.getEventType(),
                req.getEventDate(),
                req.getStartTime(),
                req.getGuestCount(),
                req.getEstimatedBudget(),
                req.getAdditionalRequirements(),
                req.getStatus(),
                req.getChangeRequestNotes(),
                req.getRejectionReason(),
                req.getAdvancePaidAmount(),
                req.getPaymentReference(),
                req.getCreatedAt(),
                req.getUpdatedAt(),
                currentQuotation,
                quotationHistory
        );
    }

    private QuotationDetails mapQuotation(CorporateQuotation q) {
        List<CorporateQuotationItem> items = quotationItemRepository.findByQuotationId(q.getId());
        List<QuotationItemDetails> itemDetails = items.stream().map(i -> new QuotationItemDetails(
                i.getId(),
                i.getMenuItemId(),
                i.getItemName(),
                i.getCategory(),
                i.getQuantity(),
                i.getUnitPrice(),
                i.getTotalPrice(),
                i.getNotes()
        )).collect(Collectors.toList());

        return new QuotationDetails(
                q.getId(),
                q.getBookingRequestId(),
                q.getVersionNumber(),
                q.getPerPersonPrice(),
                q.getSubtotal(),
                q.getTaxPercent(),
                q.getTaxAmount(),
                q.getAdditionalCharges(),
                q.getAdditionalChargesNotes(),
                q.getDiscountAmount(),
                q.getTotalAmount(),
                q.getAdvanceAmount(),
                q.getTermsAndConditions(),
                q.getStatus(),
                q.getCreatedAt(),
                itemDetails
        );
    }

    private void notifyRestaurantOwners(UUID restaurantId, String title, String message, String type, UUID refId) {
        try {
            List<UUID> owners = jdbcTemplate.query(
                    "select o.user_id from restaurants r join restaurant_owners o on o.id=r.owner_id where r.id=?",
                    (rs, n) -> rs.getObject(1, UUID.class), restaurantId);
            for (UUID u : owners) {
                notifyUser(u, title, message, type, refId);
            }
        } catch (Exception e) {
            log.error("Failed to notify restaurant owners for restaurant {}: {}", restaurantId, e.getMessage());
        }
    }

    private void notifyUser(UUID userId, String title, String message, String type, UUID refId) {
        try {
            String dedup = "CORP:" + UUID.randomUUID() + ":" + userId;
            jdbcTemplate.update(
                    "insert into notifications(id, user_id, title, message, notification_type, reference_type, reference_id, read_flag, deduplication_key, created_at, updated_at, version) " +
                            "values(?, ?, ?, ?, ?, 'CORPORATE_BOOKING', ?, false, ?, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 1) " +
                            "on conflict(user_id, deduplication_key) do nothing",
                    UUID.randomUUID(), userId, title, message, type, refId, dedup);
        } catch (Exception e) {
            log.error("Failed to insert notification for user {}: {}", userId, e.getMessage());
        }
    }
}
