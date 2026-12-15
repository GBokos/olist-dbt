-- Fonte: olist_raw.product_category_name_translation (71 linhas, de-para PT -> EN)
-- Colunas: product_category_name, product_category_name_english
-- Cuidados:
--   - Tabela pequena e estática: poderia ser um seed, mas veio junto com o dataset
--   - Conferir se toda categoria de products tem tradução

with source as (
    select * from {{ source('olist', 'product_category_name_translation') }}
),

renamed as (
    select
        cast(product_category_name as string) as product_category_name,
        cast(product_category_name_english as string) as product_category_name_english
    from source
)

select * from renamed