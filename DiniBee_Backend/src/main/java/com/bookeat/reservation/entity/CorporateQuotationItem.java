package com.bookeat.reservation.entity;

import jakarta.persistence.*;
import lombok.*;
import java.math.BigDecimal;
import java.util.UUID;

@Entity
@Table(name = "corporate_quotation_items")
@Getter
@Setter
@NoArgsConstructor
public class CorporateQuotationItem {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(nullable = false)
    private UUID quotationId;

    private UUID menuItemId;

    @Column(nullable = false, length = 150)
    private String itemName;

    @Column(length = 50)
    private String category;

    @Column(nullable = false)
    private int quantity = 1;

    @Column(nullable = false, precision = 10, scale = 2)
    private BigDecimal unitPrice = BigDecimal.ZERO;

    @Column(nullable = false, precision = 12, scale = 2)
    private BigDecimal totalPrice = BigDecimal.ZERO;

    @Column(length = 255)
    private String notes;
}
