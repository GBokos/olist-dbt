# Star schema

<!--
  Um parágrafo: o que o modelo responde (vendas por item, prazos de entrega
  por pedido, recompra por cliente) e de onde vêm os dados (staging da Olist).
-->

## Diagram

<!--
  - Só a camada de marts: fatos e dimensões. Staging fica de fora.
  - Chaves, medidas principais e alguns atributos. Marcar PK e FK.
  - Grão no comentário da PK de cada tabela.
  - Cardinalidade: ||--o{ (um para zero ou muitos); |o--o{ quando a FK pode ser nula.
  - dim_date é role-playing: uma linha de relacionamento por papel, com rótulo.
  - Sem relacionamento entre as fatos (drill-across por order_id).
  - Pré-visualizar em https://mermaid.live ou no VS Code antes do push.
-->

```mermaid
erDiagram
    %% Relacionamentos (dimensão -> fato)
    dim_customer ||--o{ fct_order_items : "customer_key"
    dim_product  ||--o{ fct_order_items : "product_key"
    dim_seller   ||--o{ fct_order_items : "seller_key"
    dim_date     ||--o{ fct_order_items : "purchase_date"

    dim_customer ||--o{ fct_orders : "customer_key"
    dim_date     ||--o{ fct_orders : "purchase_date"
    dim_date     |o--o{ fct_orders : "delivered_customer_date"
    dim_date     ||--o{ fct_orders : "estimated_delivery_date"

    fct_order_items {
        string order_item_key PK "grain: one row per order item"
        string order_id "degenerate dimension"
        int64 order_item_id
        string customer_key FK
        string product_key FK
        string seller_key FK
        date purchase_date FK
        string order_status
        timestamp shipping_limit_at
        numeric price
        numeric freight_value
    }

    fct_orders {
        string order_id PK "grain: one row per order (accumulating snapshot)"
        string customer_key FK
        date purchase_date FK
        date delivered_customer_date FK "null if not delivered"
        date estimated_delivery_date FK
        string order_status
        timestamp purchase_at
        timestamp approved_at
        timestamp delivered_carrier_at
        timestamp delivered_customer_at
        int64 approval_days "null until reached"
        int64 carrier_days
        int64 delivery_days
        int64 delivery_delay_days "delivered minus estimated"
        bool is_delivered
        bool is_late
        int64 item_count
        numeric items_total
        numeric freight_total
        numeric payment_total
        int64 payment_installments "max per order"
        int64 review_score "most recent review"
    }

    dim_customer {
        string customer_key PK "grain: one row per customer_unique_id"
        string customer_unique_id
        string customer_zip_code_prefix "from most recent order"
        string customer_city
        string customer_state
    }

    dim_product {
        string product_key PK "grain: one row per product"
        string product_id
        string product_category_name
        string product_category_name_english
        int64 product_photos_qty
        int64 product_weight_g
        int64 product_length_cm
        int64 product_height_cm
        int64 product_width_cm
    }

    dim_seller {
        string seller_key PK "grain: one row per seller"
        string seller_id
        string seller_zip_code_prefix
        string seller_city
        string seller_state
    }

    dim_date {
        date date_day PK "grain: one row per calendar day"
        int64 year
        int64 quarter
        int64 month
        string month_name
        int64 day_of_week
        bool is_weekend
    }
```

## Grain

| Model | Grain (one row per) | Type | Key |
|---|---|---|---|
| `fct_order_items` | order item | Transaction fact | `order_item_key` (hash of `order_id` + `order_item_id`) |
| `fct_orders` | order | Accumulating snapshot fact | `order_id` |
| `dim_customer` | person (`customer_unique_id`) | Dimension | `customer_key` |
| `dim_product` | product | Dimension | `product_key` |
| `dim_seller` | seller | Dimension | `seller_key` |
| `dim_date` | calendar day | Dimension | `date_day` |

## Design decisions

### Two facts instead of one

Order items and orders have different grains, and each fact table has one grain. `fct_order_items` is the most atomic level available and answers sales questions (revenue, freight, products, sellers). `fct_orders` answers questions about the order as a whole, such as delivery times. Order attributes (dates, status, customer) are repeated on every item row. This does not add rows, and BigQuery's columnar storage compresses the repetition.

A third option was one fact per source table (`fct_order_items`, `fct_order_payments`, `fct_order_reviews`). It keeps more detail, but leaves delivery questions without a table at the right grain. `fct_order_payments` can be added later, without changing the other models, if a question needs payment-level detail (for example, voucher usage).

### Payments and reviews stay out of the item fact

Payments are recorded per order, not per item. On the item fact, the amount paid would repeat on every row, and a `sum()` would count the order several times: an order with 3 items and R$ 300 paid would add up to R$ 900. Some orders have more than one review (99,224 reviews for 98,673 orders), so joining reviews to items would multiply rows. A clear column name does not fix this, because the BI tool is what does the summing. Payments and reviews are aggregated per order in `fct_orders`.

### Which dimensions each fact joins

`fct_order_items` joins customer, product, seller and date. `fct_orders` joins only customer and date: an order can have several products and several sellers, so those dimensions are not at the order grain.

`order_status` is also kept on `fct_order_items`, so revenue can be filtered by status (for example, delivered orders only) without joining the two facts.

### Customer grain: `customer_unique_id`

In the source, `customer_id` is created for each order (one-to-one with orders). The person is identified by `customer_unique_id`, which repeats for people who bought more than once. With one row per `customer_id`, every customer would look like a one-time buyer, and repeat purchase and lifetime value analysis would be wrong.

A person can use different addresses in different orders. The zip code prefix, city and state in `dim_customer` come from the person's most recent order.

### Surrogate keys

Dimensions use surrogate keys built with `dbt_utils.generate_surrogate_key`, and keep the natural ID as an attribute. This follows the Kimball approach, keeps the facts independent of the source IDs (`dim_customer` is keyed by person, while orders arrive with `customer_id`), and prepares the model for SCD type 2 snapshots, where a dimension can have several rows for the same natural ID. `dim_date` uses the date itself as the key.

### Category translation inside `dim_product`

The English category name is a column of `dim_product`. Keeping the translation as a separate table linked to the product dimension would be a snowflake schema, which Kimball avoids: it adds a join for every query and gives nothing back in a dimension this small.

### Geolocation left out

The geolocation table has about 1 million rows, with several coordinates for each zip code prefix. A direct join would multiply rows. Customers and sellers already have city and state, which cover the current questions. If a map or distance analysis is needed later, the coordinates can be aggregated per prefix first (for example, the average latitude and longitude).

### Date roles

`dim_date` is a role-playing dimension: the same table is used as purchase date, delivery date and estimated delivery date. Only these three roles are linked to `dim_date`. Approval and carrier handoff stay as timestamps on `fct_orders`, to keep the model simple. More roles can be added if needed.

### Accumulating snapshot: `fct_orders`

The order is a process with a clear start and end (purchase, approval, carrier handoff, delivery), so `fct_orders` is an accumulating snapshot: one row per order, one column per milestone. Each row has:

- **Milestones:** `purchase_at`, `approved_at`, `delivered_carrier_at`, `delivered_customer_at`, `estimated_delivery_date`.
- **Intervals:** days to approval, to carrier handoff and to delivery, and `delivery_delay_days` (actual minus estimated delivery).
- **Flags:** `is_delivered`, `is_late`.
- **Order-level aggregates:** item count, items total, freight total, payment total, number of installments (the maximum in the order) and the score of the most recent review.

A milestone that was not reached is null, and so is any interval that depends on it. Canceled or undelivered orders get null intervals, never zero, so they do not pull averages down. Time between steps is a subtraction between two columns of the same row, and open orders are easy to find (for example, `delivered_carrier_at is not null and delivered_customer_at is null`).

The Olist data is static, so `fct_orders` is a regular table here. In production it would be an incremental model with `unique_key = order_id`, updating orders that changed and inserting new ones. This is different from `dbt snapshot`, which keeps every version of a row (SCD type 2); the accumulating snapshot overwrites the row.

### Analyzing both facts together

The two facts are not joined directly. `order_id` is a degenerate dimension on both, and questions that need both use drill-across: aggregate each fact to the order level first, then join the results. Joining the facts row by row would repeat order-level values on every item.
