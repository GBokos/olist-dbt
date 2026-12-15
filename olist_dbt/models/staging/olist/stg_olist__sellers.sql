-- Fonte: olist_raw.sellers (1 linha por vendedor)
-- Colunas: seller_id, seller_zip_code_prefix (INTEGER), seller_city, seller_state
-- Cuidados:
--   - CEP veio como número: voltar para texto com 5 dígitos

with source as (
    select * from {{ source('olist', 'sellers') }}
),

renamed as (
    select
        cast(seller_id as string) as seller_id,
        lpad(cast(seller_zip_code_prefix as string), 5, '0') as seller_zip_code_prefix,
        cast(seller_city as string) as seller_city,
        cast(seller_state as string) as seller_state
    from source
)

select * from renamed