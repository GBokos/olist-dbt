-- Fonte: olist_raw.products (1 linha por produto)
-- Colunas: product_id, product_category_name, product_name_lenght,
--          product_description_lenght, product_photos_qty, product_weight_g,
--          product_length_cm, product_height_cm, product_width_cm
-- Cuidados:
--   - Erro de grafia na origem: "lenght" -> renomear para "length"
--   - product_category_name está em português e pode ser nulo

with source as (
    select * from {{ source('olist', 'products') }}
),

renamed as (
    select
        cast(product_id as string) as product_id,
        cast(product_category_name as string) as product_category_name,
        cast(product_name_lenght as int64) as product_name_length,
        cast(product_description_lenght as int64) as product_description_length,
        cast(product_photos_qty as int64) as product_photos_qty,
        cast(product_weight_g as int64) as product_weight_g,
        cast(product_length_cm as int64) as product_length_cm,
        cast(product_height_cm as int64) as product_height_cm,
        cast(product_width_cm as int64) as product_width_cm
    from source
)

select * from renamed