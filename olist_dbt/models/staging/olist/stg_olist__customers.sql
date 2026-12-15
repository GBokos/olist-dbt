-- Fonte: olist_raw.customers (1 linha por customer_id = cliente de um pedido)
-- Colunas: customer_id, customer_unique_id, customer_zip_code_prefix (INTEGER),
--          customer_city, customer_state
-- Cuidados:
--   - CEP veio como número: voltar para texto com 5 dígitos (zero à esquerda)
--   - customer_unique_id é a pessoa; customer_id muda a cada pedido

with source as (
    select * from {{ source('olist', 'customers') }}
),

renamed as (
    select
        cast(customer_id as string) as customer_id,
        cast(customer_unique_id as string) as customer_unique_id,
        lpad(cast(customer_zip_code_prefix as string), 5, '0') as customer_zip_code_prefix,
        cast(customer_city as string) as customer_city,
        cast(customer_state as string) as customer_state
    from source
)

select * from renamed