-- Fonte: olist_raw.orders (1 linha por pedido)
-- Colunas: order_id, customer_id, order_status, order_purchase_timestamp,
--          order_approved_at, order_delivered_carrier_date,
--          order_delivered_customer_date, order_estimated_delivery_date (todas TIMESTAMP)
-- Cuidados:
--   - Padronizar os nomes das datas (ex.: sufixo _at para timestamps)
--   - Datas de entrega podem ser nulas (pedido não entregue/cancelado)


with source as (
    select * from {{ source('olist', 'orders') }}
),

renamed as (
    select
        cast(order_id as string) as order_id,
        cast(customer_id as string) as customer_id,
        cast(order_status as string) as order_status,
        cast(order_purchase_timestamp as timestamp) as purchase_at,
        cast(order_approved_at as timestamp) as approved_at,
        cast(order_delivered_carrier_date as timestamp) as delivered_carrier_at,
        cast(order_delivered_customer_date as timestamp) as delivered_customer_at,
        -- sempre vem com 00:00:00: é uma data, não um instante
        cast(order_estimated_delivery_date as date) as estimated_delivery_date
    from source
)

select * from renamed