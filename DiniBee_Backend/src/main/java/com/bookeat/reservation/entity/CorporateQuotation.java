package com.bookeat.reservation.entity;

import jakarta.persistence.*;
import lombok.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "corporate_quotations")
@Getter
@Setter
@NoArgsConstructor
public class CorporateQuotation {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(nullable = false)
    private UUID bookingRequestId;

    @Column(nullable = false)
    private int versionNumber = 1;

    @Column(precision = 10, scale = 2)
    private BigDecimal perPersonPrice = BigDecimal.ZERO;

    @Column(nullable = false, precision = 12, scale = 2)
    private BigDecimal subtotal = BigDecimal.ZERO;

    @Column(precision = 5, scale = 2)
    private BigDecimal taxPercent = new BigDecimal("5.0");

    @Column(precision = 12, scale = 2)
    private BigDecimal taxAmount = BigDecimal.ZERO;

    @Column(precision = 12, scale = 2)
    private BigDecimal additionalCharges = BigDecimal.ZERO;

    @Column(length = 255)
    private String additionalChargesNotes;

    @Column(precision = 12, scale = 2)
    private BigDecimal discountAmount = BigDecimal.ZERO;

    @Column(nullable = false, precision = 12, scale = 2)
    private BigDecimal totalAmount = BigDecimal.ZERO;

    @Column(nullable = false, precision = 12, scale = 2)
    private BigDecimal advanceAmount = BigDecimal.ZERO;

    @Column(columnDefinition = "TEXT")
    private String termsAndConditions;

    @Column(nullable = false, length = 30)
    private String status = "SENT";

    @Column(nullable = false, updatable = false)
    private Instant createdAt = Instant.now();
}
