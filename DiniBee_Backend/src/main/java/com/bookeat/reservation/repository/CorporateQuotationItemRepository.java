package com.bookeat.reservation.repository;

import com.bookeat.reservation.entity.CorporateQuotationItem;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

@Repository
public interface CorporateQuotationItemRepository extends JpaRepository<CorporateQuotationItem, UUID> {
    List<CorporateQuotationItem> findByQuotationId(UUID quotationId);
    void deleteByQuotationId(UUID quotationId);
}
