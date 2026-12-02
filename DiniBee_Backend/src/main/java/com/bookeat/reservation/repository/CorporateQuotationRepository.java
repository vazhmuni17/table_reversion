package com.bookeat.reservation.repository;

import com.bookeat.reservation.entity.CorporateQuotation;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface CorporateQuotationRepository extends JpaRepository<CorporateQuotation, UUID> {
    List<CorporateQuotation> findByBookingRequestIdOrderByVersionNumberDesc(UUID bookingRequestId);
    Optional<CorporateQuotation> findTopByBookingRequestIdOrderByVersionNumberDesc(UUID bookingRequestId);
}
