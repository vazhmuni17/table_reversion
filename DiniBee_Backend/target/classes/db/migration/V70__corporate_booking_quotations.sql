CREATE TABLE IF NOT EXISTS corporate_booking_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    booking_number VARCHAR(32) NOT NULL UNIQUE,
    customer_id UUID NOT NULL REFERENCES users(id),
    restaurant_id UUID NOT NULL REFERENCES restaurants(id),
    company_name VARCHAR(150) NOT NULL,
    contact_person VARCHAR(100) NOT NULL,
    contact_email VARCHAR(150) NOT NULL,
    contact_phone VARCHAR(30) NOT NULL,
    event_type VARCHAR(50) NOT NULL DEFAULT 'TEAM_LUNCH',
    event_date DATE NOT NULL,
    start_time TIME NOT NULL,
    guest_count INT NOT NULL,
    estimated_budget NUMERIC(12,2) DEFAULT 0,
    additional_requirements TEXT,
    status VARCHAR(40) NOT NULL DEFAULT 'REQUESTED',
    change_request_notes TEXT,
    rejection_reason TEXT,
    current_quotation_id UUID,
    advance_paid_amount NUMERIC(12,2) DEFAULT 0,
    payment_reference VARCHAR(100),
    version BIGINT NOT NULL DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS corporate_quotations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    booking_request_id UUID NOT NULL REFERENCES corporate_booking_requests(id) ON DELETE CASCADE,
    version_number INT NOT NULL DEFAULT 1,
    per_person_price NUMERIC(10,2) DEFAULT 0,
    subtotal NUMERIC(12,2) NOT NULL DEFAULT 0,
    tax_percent NUMERIC(5,2) DEFAULT 5.0,
    tax_amount NUMERIC(12,2) DEFAULT 0,
    additional_charges NUMERIC(12,2) DEFAULT 0,
    additional_charges_notes VARCHAR(255),
    discount_amount NUMERIC(12,2) DEFAULT 0,
    total_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
    advance_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
    terms_and_conditions TEXT,
    status VARCHAR(30) NOT NULL DEFAULT 'SENT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS corporate_quotation_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    quotation_id UUID NOT NULL REFERENCES corporate_quotations(id) ON DELETE CASCADE,
    menu_item_id UUID,
    item_name VARCHAR(150) NOT NULL,
    category VARCHAR(50),
    quantity INT NOT NULL DEFAULT 1,
    unit_price NUMERIC(10,2) NOT NULL DEFAULT 0,
    total_price NUMERIC(12,2) NOT NULL DEFAULT 0,
    notes VARCHAR(255)
);

CREATE INDEX IF NOT EXISTS idx_corp_req_customer ON corporate_booking_requests(customer_id);
CREATE INDEX IF NOT EXISTS idx_corp_req_restaurant ON corporate_booking_requests(restaurant_id);
CREATE INDEX IF NOT EXISTS idx_corp_req_status ON corporate_booking_requests(status);
CREATE INDEX IF NOT EXISTS idx_corp_quot_booking ON corporate_quotations(booking_request_id);
CREATE INDEX IF NOT EXISTS idx_corp_quot_items_quot ON corporate_quotation_items(quotation_id);
