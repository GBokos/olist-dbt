-- Fonte: olist_raw.geolocation (~1M linhas)
-- Colunas: geolocation_zip_code_prefix (INTEGER), geolocation_lat, geolocation_lng,
--          geolocation_city, geolocation_state
-- Cuidados:
--   - CEP veio como número: voltar para texto com 5 dígitos
--   - Vários registros por CEP (não é uma linha por CEP). No staging, só renomear;
--     a agregação por CEP fica para uma camada posterior

with source as (
    select * from {{ source('olist', 'geolocation') }}
),

renamed as (
    select
        lpad(cast(geolocation_zip_code_prefix as string), 5, '0') as geolocation_zip_code_prefix,
        cast(geolocation_lat as float64) as geolocation_lat,
        cast(geolocation_lng as float64) as geolocation_lng,
        cast(geolocation_city as string) as geolocation_city,
        cast(geolocation_state as string) as geolocation_state
    from source
)

select * from renamed