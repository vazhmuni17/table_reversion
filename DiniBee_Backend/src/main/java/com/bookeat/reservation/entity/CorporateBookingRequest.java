package com.bookeat.reservation.entity;

import com.bookeat.common.entity.BaseEntity;
import jakarta.persistence.*;
import lombok.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.UUID;

@Entity
@Table(name = "corporate_booking_requests")
@Getter
@Setter
@NoArgsConstructor
public class CorporateBookingRequest extends BaseEntity {

    @Column(nullable = false, unique = true, length = 32)
    private String bookingNumber;

    @Column(nullable = false)
    private UUID customerId;

    @Column(nullable = false)
    private UUID restaurantId;

    @Column(nullable = false, length = 150)
    private String companyName;

    @Column(nullable = false, length = 100)
    private String contactPerson;

    @Column(nullable = false, length = 150)
    private String contactEmail;

    @Column(nullable = false, length = 30)
    private String contactPhone;

    @Column(nullable = false, length = 50)
    private String eventType;

    @Column(nullable = false)
    private LocalDate eventDate;

    @Column(nullable = false)
    private LocalTime startTime;

    @Column(nullable = false)
    private int guestCount;

    @Column(precision = 12, scale = 2)
    private BigDecimal estimatedBudget;

    @Column(columnDefinition = "TEXT")
    private String additionalRequirements;

    @Column(nullable = false, length = 40)
    private String status = "REQUESTED";

    @Column(columnDefinition = "TEXT")
    private String changeRequestNotes;

    @Column(columnDefinition = "TEXT")
    private String rejectionReason;

    private UUID currentQuotationId;

    @Column(precision = 12, scale = 2)
    private BigDecimal advancePaidAmount = BigDecimal.ZERO;

    @Column(length = 100)
    private String paymentReference;
}
