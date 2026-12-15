-- Fonte: olist_raw.order_items (1 linha por item de pedido)
-- Colunas: order_id, order_item_id, product_id, seller_id, shipping_limit_date (TIMESTAMP),
--          price (FLOAT), freight_value (FLOAT)
-- Cuidados:
--   - Chave = order_id + order_item_id (order_item_id é a posição do item no pedido)
--   - Valores em dinheiro vieram como FLOAT: avaliar NUMERIC

with source as (
    select * from {{ source('olist', 'order_items') }}
),

renamed as (
    select
        cast(order_id as string) as order_id,
        cast(order_item_id as int64) as order_item_id,
        cast(product_id as string) as product_id,
        cast(seller_id as string) as seller_id,
        cast(shipping_limit_date as timestamp) as shipping_limit_at,
        -- float é aproximado: arredondar antes de virar numeric (exato)
        cast(round(price, 2) as numeric) as price,
        cast(round(freight_value, 2) as numeric) as freight_value
    from source
)

select * from renamed