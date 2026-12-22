{{ config(materialized='external', location='data/data_output/mart_revenue_daily.csv') }}

-- Money per day (scheduled pickup date), busline, customer type and payment mode.
--
-- Revenue rule: a booking brings revenue when its payment_status is paid or invoiced.
-- refunded and not_charged bookings bring none (refunds are shown apart).
--   gross amount     = initial_price (price before discount, VAT excluded)
--   discount amount  = discount_amount
--   net revenue      = paid_amount - vat_amount (what the operator keeps, VAT excluded)
--   VAT              = vat_amount
--   paid amount      = paid_amount (VAT included, what the rider or company pays)

with bookings as (
    select
        cast(scheduled_pickup_at as date) as date_ride,
        busline_id,
        busline_name,
        customer_type,
        payment_mode,
        booking_id,
        booking_status,
        payment_status,
        payment_status in ('paid', 'invoiced') as is_billed,
        has_promo,
        coalesce(initial_price, 0) as initial_price,
        coalesce(discount_amount, 0) as discount_amount,
        coalesce(vat_amount, 0) as vat_amount,
        coalesce(paid_amount, 0) as paid_amount
    from {{ ref('int_bookings_enriched') }}
)

select
    date_ride,
    case when dayofweek(date_ride) in (0, 6) then 'weekend' else 'weekday' end as day_type,
    busline_id,
    busline_name,
    customer_type,
    payment_mode,
    count(distinct booking_id) as count_bookings,
    count(distinct booking_id) filter (where is_billed) as count_billed_bookings,
    count(distinct booking_id) filter (where is_billed and has_promo) as count_billed_promo_bookings,
    count(distinct booking_id) filter (where payment_status = 'refunded') as count_refunded_bookings,
    round(coalesce(sum(initial_price) filter (where is_billed), 0), 2) as gross_amount,
    round(coalesce(sum(discount_amount) filter (where is_billed), 0), 2) as discount_amount,
    round(coalesce(sum(paid_amount - vat_amount) filter (where is_billed), 0), 2) as net_revenue,
    round(coalesce(sum(vat_amount) filter (where is_billed), 0), 2) as vat_amount,
    round(coalesce(sum(paid_amount) filter (where is_billed), 0), 2) as paid_amount,
    round(coalesce(sum(paid_amount) filter (where payment_status = 'refunded'), 0), 2) as refunded_amount,
    -- revenue that was not collected because the booking was cancelled or a no-show and not charged
    round(coalesce(sum(initial_price) filter (where payment_status = 'not_charged'), 0), 2) as not_charged_gross_amount,
    round(sum(paid_amount - vat_amount) filter (where is_billed) / nullif(count(distinct booking_id) filter (where is_billed), 0), 2) as avg_net_revenue_per_booking
from bookings
{{ dbt_utils.group_by(6) }}
