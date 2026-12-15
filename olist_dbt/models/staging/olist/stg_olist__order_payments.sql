-- Fonte: olist_raw.order_payments (1 linha por pagamento de um pedido)
-- Colunas: order_id, payment_sequential, payment_type, payment_installments,
--          payment_value (FLOAT)
-- Cuidados:
--   - Chave = order_id + payment_sequential (um pedido pode ter vários pagamentos)
--   - payment_value: avaliar NUMERIC
--   - Conferir os valores distintos de payment_type (existe 'not_defined')

with source as (
    select * from {{ source('olist', 'order_payments') }}
),

renamed as (
    select
        cast(order_id as string) as order_id,
        cast(payment_sequential as int64) as payment_sequential,
        cast(payment_type as string) as payment_type,
        cast(payment_installments as int64) as payment_installments,
        -- float é aproximado: arredondar antes de virar numeric (exato)
        cast(round(payment_value, 2) as numeric) as payment_value
    from source
)

select * from renamed
