-- Fonte: olist_raw.order_reviews
-- Colunas: review_id, order_id, review_score, review_comment_title,
--          review_comment_message, review_creation_date (TIMESTAMP),
--          review_answer_timestamp (TIMESTAMP)
-- Cuidados:
--   - Conferir se review_id é único (spoiler: vale a pena checar)
--   - review_creation_date é TIMESTAMP, mas o nome diz "date": decidir o tipo

with source as (
    select * from {{ source('olist', 'order_reviews') }}
),

renamed as (
    select
        {{ dbt_utils.generate_surrogate_key(['review_id', 'order_id']) }} as review_order_key,
        cast(review_id as string) as review_id,
        cast(order_id as string) as order_id,
        cast(review_score as int64) as review_score,
        cast(review_comment_title as string) as review_comment_title,
        cast(review_comment_message as string) as review_comment_message,
        cast(review_creation_date as timestamp) as review_creation_at,
        cast(review_answer_timestamp as timestamp) as review_answer_at
    from source
)

select * from renamed