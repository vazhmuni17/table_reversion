package com.bookeat.reservation.repository;

import com.bookeat.reservation.entity.CorporateBookingRequest;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface CorporateBookingRequestRepository extends JpaRepository<CorporateBookingRequest, UUID> {
    Page<CorporateBookingRequest> findByCustomerId(UUID customerId, Pageable pageable);
    Page<CorporateBookingRequest> findByRestaurantId(UUID restaurantId, Pageable pageable);
    Optional<CorporateBookingRequest> findByIdAndCustomerId(UUID id, UUID customerId);
    Optional<CorporateBookingRequest> findByIdAndRestaurantId(UUID id, UUID restaurantId);
    Optional<CorporateBookingRequest> findByBookingNumber(String bookingNumber);
}
